import models.io.upbound.platform.aws.v1alpha1 as awsv1alpha1
import models.io.upbound.platform.azure.v1alpha1 as azurev1alpha1
import models.io.upbound.platform.gcp.v1alpha1 as gcpv1alpha1
import models.io.upbound.platform.observe.v1alpha1 as observev1alpha1
import models.io.upbound.platform.gitops.v1alpha1 as gitopsv1alpha1
import argocd

oxr = option("params").oxr
_ocds = option("params").ocds
_dxr = option("params").dxr

params = oxr.spec.parameters

# Extract parameters from XR
cloud = params.cloud
id = params.id
region = params.region
deletionPolicy = params.deletionPolicy or "Delete"
providerConfigName = params.providerConfigName or "default"
version = params.version
nodeCount = params.nodes.count
instanceType = params.nodes.instanceType
iamPrincipalArn = params?.iam?.roleArn or params?.iam?.userArn
gitopsOperator = params.gitops.operator
gitopsGit = params.gitops.git
prometheusVersion = params?.operators?.prometheus?.version
fluxVersion = params?.operators?.flux?.version
fluxSyncVersion = params?.operators?.fluxSync?.version
argocdVersion = params?.operators?.argocd?.version or "5.51.1"

# Namespaced managed resources have no deletionPolicy: Orphan drops Delete.
managementPolicies = ["Create", "Observe", "Update", "LateInitialize"] if deletionPolicy == "Orphan" else ["*"]

# Crossplane labels every composed resource with the root XR's name; the AWS
# Load Balancer Controller finds the EKS cluster by it.
rootName = oxr.metadata?.labels?["crossplane.io/composite"] or oxr.metadata.name

_metadata = lambda resourceName: str, suffix: str -> any {
    {
        name = "{}-{}".format(id, suffix)
        annotations = {"krm.kcl.dev/composition-resource-name" = resourceName}
    }
}

_isReady = lambda resourceName: str -> bool {
    len([c for c in (_ocds?[resourceName]?.Resource?.status?.conditions or []) if c.type == "Ready" and c.status == "True"]) > 0
}

_exists = lambda resourceName: str -> bool {
    resourceName in _ocds
}

_clusterTypes = {
    "aws": {resourceName = "EKS", apiVersion = "aws.platform.upbound.io/v1alpha1", kind = "EKS"}
    "azure": {resourceName = "AKS", apiVersion = "azure.platform.upbound.io/v1alpha1", kind = "AKS"}
    "gcp": {resourceName = "GKE", apiVersion = "gcp.platform.upbound.io/v1alpha1", kind = "GKE"}
}
_clusterResourceName = _clusterTypes[cloud].resourceName

# The cloud's Kubernetes cluster managed resource, composed by EKS, AKS or GKE.
_clusterManagedTypes = {
    "aws": {apiVersion = "eks.aws.m.upbound.io/v1beta1", kind = "Cluster"}
    "azure": {apiVersion = "containerservice.azure.m.upbound.io/v1beta1", kind = "KubernetesCluster"}
    "gcp": {apiVersion = "container.gcp.m.upbound.io/v1beta1", kind = "Cluster"}
}

# Kinds of the composed resources, by composition-resource-name, for Usages.
_types = {
    "Network": {apiVersion = "{}.platform.upbound.io/v1alpha1".format(cloud), kind = "Network"}
    "EKS": _clusterTypes.aws
    "AKS": _clusterTypes.azure
    "GKE": _clusterTypes.gcp
    "AWSLBController": {apiVersion = "aws.platform.upbound.io/v1alpha1", kind = "AWSLBController"}
    "Oss": {apiVersion = "observe.platform.upbound.io/v1alpha1", kind = "Oss"}
    "Flux": {apiVersion = "gitops.platform.upbound.io/v1alpha1", kind = "Flux"}
    "argocdRelease": {apiVersion = "helm.m.crossplane.io/v1beta1", kind = "Release"}
    "argocdApplicationSet": {apiVersion = "kubernetes.m.crossplane.io/v1alpha1", kind = "Object"}
    # Not composed by the Cluster itself: selected by the root's label.
    "KubernetesCluster": _clusterManagedTypes[cloud] | {
        selector.matchLabels = {"crossplane.io/composite" = rootName}
    }
}

# Keeps `used` until `user` is gone. Emitted once both exist, so that the
# selectors resolve; each of these kinds is composed at most once per Cluster.
# An XR is gone as soon as it is deleted, before its composed resources: a
# user that must outlive those is selected as a managed resource.
# The keys of and by are quoted: KCL resolves an unquoted key that matches a
# name in scope to that name's value.
_usage = lambda used: str, user: str -> any {
    {
        apiVersion = "protection.crossplane.io/v1beta1"
        kind = "Usage"
        metadata = {
            name = "{}-{}-by-{}".format(id, used.lower(), user.lower())
            annotations = {
                "krm.kcl.dev/composition-resource-name" = "usage{}By{}{}".format(used, user[0].upper(), user[1:])
                "krm.kcl.dev/ready" = "True"
            }
        }
        spec = {
            replayDeletion = True
            "of" = {
                apiVersion = _types[used].apiVersion
                kind = _types[used].kind
                resourceSelector.matchControllerRef = True
            }
            "by" = {
                apiVersion = _types[user].apiVersion
                kind = _types[user].kind
                resourceSelector = _types[user]?.selector or {matchControllerRef = True}
            }
        }
    }
}

# Two availability zones per AWS region for the subnets.
_awsZones = {
    "us-west-1": ["us-west-1b", "us-west-1c"]
    "ap-northeast-1": ["ap-northeast-1a", "ap-northeast-1c"]
}
_zones = _awsZones[region] if region in _awsZones else ["{}a".format(region), "{}b".format(region)]

_items = []

# Network and cluster
if cloud == "aws":
    _items += [
        awsv1alpha1.Network{
            metadata = _metadata("Network", "network")
            spec.parameters = {
                id = id
                region = region
                managementPolicies = managementPolicies
                providerConfigName = providerConfigName
                subnets = [
                    {availabilityZone = _zones[0], type = "public", cidrBlock = "192.168.0.0/18"}
                    {availabilityZone = _zones[1], type = "public", cidrBlock = "192.168.64.0/18"}
                    {availabilityZone = _zones[0], type = "private", cidrBlock = "192.168.128.0/18"}
                    {availabilityZone = _zones[1], type = "private", cidrBlock = "192.168.192.0/18"}
                ]
            }
        }
        awsv1alpha1.EKS{
            metadata = _metadata("EKS", "eks") | {
                labels = {
                    # The AWS Load Balancer Controller's Usage selects its EKS by this label.
                    "platform.upbound.io/deletion-ordering" = "enabled"
                }
            }
            spec.parameters = {
                id = id
                region = region
                managementPolicies = managementPolicies
                providerConfigName = providerConfigName
                if version:
                    version = version
                accessConfig = {
                    authenticationMode = "API_AND_CONFIG_MAP"
                    bootstrapClusterCreatorAdminPermissions = True
                }
                nodes = {
                    count = nodeCount
                    instanceType = instanceType
                }
                if iamPrincipalArn:
                    iam.principalArn = iamPrincipalArn
            }
        }
    ]
elif cloud == "azure":
    _items += [
        azurev1alpha1.Network{
            metadata = _metadata("Network", "network")
            spec.parameters = {
                id = id
                region = region
                addressRange = "10.1.0.0/16"
                generalSubnetRange = "10.1.1.0/24"
                managementPolicies = managementPolicies
                providerConfigName = providerConfigName
            }
        }
        azurev1alpha1.AKS{
            metadata = _metadata("AKS", "aks")
            spec.parameters = {
                id = id
                region = region
                managementPolicies = managementPolicies
                providerConfigName = providerConfigName
                if version:
                    version = version
                nodes = {
                    count = nodeCount
                    instanceType = instanceType
                }
            }
        }
    ]
elif cloud == "gcp":
    _items += [
        gcpv1alpha1.Network{
            metadata = _metadata("Network", "network")
            spec.parameters = {
                id = id
                region = region
                managementPolicies = managementPolicies
                providerConfigName = providerConfigName
            }
        }
        gcpv1alpha1.GKE{
            metadata = _metadata("GKE", "gke")
            spec.parameters = {
                id = id
                region = region
                managementPolicies = managementPolicies
                providerConfigName = providerConfigName
                if version:
                    version = version
                nodes = {
                    count = nodeCount
                    instanceType = instanceType
                }
            }
        }
    ]

# AWS: the Load Balancer Controller goes in once EKS is ready, before the other
# charts (its webhook would otherwise reject their Services). Kept once it exists.
_observedVpcId = _ocds?["Network"]?.Resource?.status?.vpcId
if cloud == "aws" and (_isReady("EKS") or _exists("AWSLBController")):
    _items += [
        awsv1alpha1.AWSLBController{
            metadata = _metadata("AWSLBController", "lb-controller")
            spec.parameters = {
                managementPolicies = managementPolicies
                providerConfigName = providerConfigName
                region = region
                helm.providerConfigName = id
                clusterNameSelector.matchLabels = {
                    "crossplane.io/composite" = rootName
                }
                # Spares the controller the EC2 metadata lookup.
                if _observedVpcId:
                    vpcId = _observedVpcId
            }
        }
    ]

# The other charts wait for the Load Balancer Controller on AWS and for the
# cluster elsewhere. Each is kept once it exists.
_readyForHelm = _isReady("AWSLBController") if cloud == "aws" else _isReady(_clusterResourceName)

if _readyForHelm or _exists("Oss"):
    _items += [
        observev1alpha1.Oss{
            metadata = _metadata("Oss", "oss")
            spec.parameters = {
                id = id
                managementPolicies = managementPolicies
                if prometheusVersion:
                    operators.prometheus.version = prometheusVersion
            }
        }
    ]

if gitopsOperator == "flux" and (_readyForHelm or _exists("Flux")):
    _items += [
        gitopsv1alpha1.Flux{
            metadata = _metadata("Flux", "flux")
            spec.parameters = {
                managementPolicies = managementPolicies
                providerConfigName = id
                operators = {
                    if fluxVersion:
                        flux.version = fluxVersion
                    if fluxSyncVersion:
                        fluxSync.version = fluxSyncVersion
                }
                source.git = {
                    url = gitopsGit.url
                    ref = gitopsGit.ref
                    if gitopsGit?.path:
                        path = gitopsGit.path
                    if gitopsGit?.interval:
                        interval = gitopsGit.interval
                    if gitopsGit?.timeout:
                        timeout = gitopsGit.timeout
                }
            }
        }
    ]

if gitopsOperator == "argocd" and (_readyForHelm or _exists("argocdRelease")):
    _items += argocd.resources(argocd.ArgoCDInput{
        providerConfigName = id
        managementPolicies = managementPolicies
        version = argocdVersion
        # redis-ha runs 3 replicas with hard pod anti-affinity.
        highAvailability = nodeCount >= 3
        gitUrl = gitopsGit.url
        gitRefName = gitopsGit.ref.name
        gitPath = gitopsGit?.path
        ingressUrl = params?.gitops?.ingressUrl
        oidcConfig = params?.gitops?.oidcConfig
    })

# Teardown order: in-cluster components, then (AWS) the Load Balancer
# Controller, which removes the load balancers it made, then the cluster, then
# its network: the network stays until the cloud's cluster is deleted.
_inCluster = ["Oss", "Flux", "argocdRelease", "argocdApplicationSet"]
_usages = [[_clusterResourceName, c] for c in _inCluster + ["AWSLBController"]]
_usages += [["AWSLBController", c] for c in _inCluster]
_items += [_usage(u[0], u[1]) for u in _usages if _exists(u[0]) and _exists(u[1])]
if _exists("Network") and _exists(_clusterResourceName):
    _items += [_usage("Network", "KubernetesCluster")]

_kubeconfigSecretNames = {
    "aws": "{}-ekscluster".format(id)
    "azure": "{}-aks-akscluster".format(id)
    "gcp": "{}-gkecluster".format(id)
}
_subnetIds = _ocds?["Network"]?.Resource?.status?.subnetIds

_dxr = _dxr | {
    status = {
        providerConfigName = id
        kubeconfigSecretRef = {
            name = _kubeconfigSecretNames[cloud]
            key = "kubeconfig"
        }
        if _subnetIds:
            subnetIds = _subnetIds
    }
}

items = _items + [_dxr]
