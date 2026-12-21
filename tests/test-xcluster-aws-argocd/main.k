import models.io.upbound.dev.meta.v1alpha1 as metav1alpha1
import models.io.upbound.platform.aws.v1alpha1 as platformawsv1alpha1
import models.io.upbound.platform.observe.v1alpha1 as observev1alpha1
import models.io.crossplane.helmm.v1beta1 as helmmv1beta1
import models.io.crossplane.kubernetesm.v1alpha1 as kubernetesmv1alpha1
import models.io.crossplane.protection.v1beta1 as protectionv1beta1

# Every component exists and is ready: the Cluster composes all of them and
# the Usages that order their deletion.
_items = [
    metav1alpha1.CompositionTest{
        metadata.name: "test-xcluster-aws-argocd"
        spec = {
            assertResources: [
                {
                    apiVersion = "caas.upbound.io/v1alpha1"
                    kind = "Cluster"
                    metadata = {
                        name = "caas-aws-argocd"
                        namespace = "default"
                    }
                    spec.parameters = {
                        cloud = "aws"
                        id = "caas-aws-argocd"
                        deletionPolicy = "Delete"
                    }
                    status = {
                        providerConfigName = "caas-aws-argocd"
                        kubeconfigSecretRef = {
                            name = "caas-aws-argocd-ekscluster"
                            key = "kubeconfig"
                        }
                        subnetIds = ["subnet-1", "subnet-2", "subnet-3", "subnet-4"]
                    }
                }
                platformawsv1alpha1.Network{
                    metadata = {
                        name = "caas-aws-argocd-network"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Network"
                        }
                    }
                    spec.parameters = {
                        id = "caas-aws-argocd"
                        region = "us-west-2"
                        managementPolicies = ["*"]
                        providerConfigName = "default"
                        subnets = [
                            {availabilityZone = "us-west-2a", type = "public", cidrBlock = "192.168.0.0/18"}
                            {availabilityZone = "us-west-2b", type = "public", cidrBlock = "192.168.64.0/18"}
                            {availabilityZone = "us-west-2a", type = "private", cidrBlock = "192.168.128.0/18"}
                            {availabilityZone = "us-west-2b", type = "private", cidrBlock = "192.168.192.0/18"}
                        ]
                    }
                }
                platformawsv1alpha1.EKS{
                    metadata = {
                        name = "caas-aws-argocd-eks"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-argocd"
                            "platform.upbound.io/deletion-ordering" = "enabled"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "EKS"
                        }
                    }
                    spec.parameters = {
                        id = "caas-aws-argocd"
                        region = "us-west-2"
                        managementPolicies = ["*"]
                        providerConfigName = "default"
                        version = "1.34"
                        nodes = {
                            count = 3
                            instanceType = "t3.small"
                        }
                        accessConfig = {
                            authenticationMode = "API_AND_CONFIG_MAP"
                            bootstrapClusterCreatorAdminPermissions = True
                        }
                        iam.principalArn = "arn:aws:iam::123456789012:role/AWSReservedSSO_AdministratorAccess_example"
                    }
                }
                platformawsv1alpha1.AWSLBController{
                    metadata = {
                        name = "caas-aws-argocd-lb-controller"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "AWSLBController"
                        }
                    }
                    spec.parameters = {
                        managementPolicies = ["*"]
                        providerConfigName = "default"
                        region = "us-west-2"
                        helm.providerConfigName = "caas-aws-argocd"
                        clusterNameSelector.matchLabels = {
                            "crossplane.io/composite" = "caas-aws-argocd"
                        }
                        vpcId = "vpc-12345678"
                    }
                }
                observev1alpha1.Oss{
                    metadata = {
                        name = "caas-aws-argocd-oss"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Oss"
                        }
                    }
                    spec.parameters = {
                        id = "caas-aws-argocd"
                        managementPolicies = ["*"]
                        operators.prometheus.version = "67.4.0"
                    }
                }
                helmmv1beta1.Release{
                    metadata = {
                        labels = {
                            "crossplane.io/composite" = "caas-aws-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "argocdRelease"
                            "crossplane.io/external-name" = "argocd"
                        }
                    }
                    spec = {
                        managementPolicies = ["*"]
                        providerConfigRef = {
                            kind = "ProviderConfig"
                            name = "caas-aws-argocd"
                        }
                        forProvider = {
                            chart = {
                                name = "argo-cd"
                                repository = "https://argoproj.github.io/argo-helm"
                                version = "7.7.7"
                            }
                            namespace = "argocd"
                            values = {
                                "redis-ha" = {
                                    enabled = True
                                }
                                server.url = "argocd.example.com"
                                global.domain = "argocd.example.com"
                            }
                        }
                    }
                }
                kubernetesmv1alpha1.Object{
                    metadata = {
                        labels = {
                            "crossplane.io/composite" = "caas-aws-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "argocdApplicationSet"
                        }
                    }
                    spec = {
                        managementPolicies = ["*"]
                        providerConfigRef = {
                            kind = "ProviderConfig"
                            name = "caas-aws-argocd"
                        }
                        forProvider.manifest = {
                            apiVersion = "argoproj.io/v1alpha1"
                            kind = "ApplicationSet"
                            metadata = {
                                name = "caas-aws-argocd"
                                namespace = "argocd"
                            }
                            spec.generators = [
                                {
                                    matrix.generators = [
                                        {
                                            git = {
                                                repoURL = "https://github.com/upbound/configuration-gitops-argocd.git"
                                                revision = "main"
                                                files = [{path = "tests/fixtures/argo-sync/components.yaml"}]
                                            }
                                        }
                                        {
                                            list = {
                                                elements = []
                                                elementsYaml = "{{ .key.components | toJson }}"
                                            }
                                        }
                                    ]
                                }
                            ]
                        }
                    }
                }
                protectionv1beta1.Usage{
                    metadata = {
                        name = "caas-aws-argocd-network-by-kubernetescluster"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageNetworkByKubernetesCluster"
                        }
                    }
                    spec = {
                        replayDeletion = True
                        of = {
                            apiVersion = "aws.platform.upbound.io/v1alpha1"
                            kind = "Network"
                            resourceSelector.matchControllerRef = True
                        }
                        by = {
                            apiVersion = "eks.aws.m.upbound.io/v1beta1"
                            kind = "Cluster"
                            resourceSelector.matchLabels = {"crossplane.io/composite" = "caas-aws-argocd"}
                        }
                    }
                }
                protectionv1beta1.Usage{
                    metadata = {
                        name = "caas-aws-argocd-eks-by-oss"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageEKSByOss"
                        }
                    }
                    spec = {
                        replayDeletion = True
                        of = {
                            apiVersion = "aws.platform.upbound.io/v1alpha1"
                            kind = "EKS"
                            resourceSelector.matchControllerRef = True
                        }
                        by = {
                            apiVersion = "observe.platform.upbound.io/v1alpha1"
                            kind = "Oss"
                            resourceSelector.matchControllerRef = True
                        }
                    }
                }
                protectionv1beta1.Usage{
                    metadata = {
                        name = "caas-aws-argocd-eks-by-argocdrelease"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageEKSByArgocdRelease"
                        }
                    }
                    spec = {
                        replayDeletion = True
                        of = {
                            apiVersion = "aws.platform.upbound.io/v1alpha1"
                            kind = "EKS"
                            resourceSelector.matchControllerRef = True
                        }
                        by = {
                            apiVersion = "helm.m.crossplane.io/v1beta1"
                            kind = "Release"
                            resourceSelector.matchControllerRef = True
                        }
                    }
                }
                protectionv1beta1.Usage{
                    metadata = {
                        name = "caas-aws-argocd-eks-by-argocdapplicationset"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageEKSByArgocdApplicationSet"
                        }
                    }
                    spec = {
                        replayDeletion = True
                        of = {
                            apiVersion = "aws.platform.upbound.io/v1alpha1"
                            kind = "EKS"
                            resourceSelector.matchControllerRef = True
                        }
                        by = {
                            apiVersion = "kubernetes.m.crossplane.io/v1alpha1"
                            kind = "Object"
                            resourceSelector.matchControllerRef = True
                        }
                    }
                }
                protectionv1beta1.Usage{
                    metadata = {
                        name = "caas-aws-argocd-eks-by-awslbcontroller"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageEKSByAWSLBController"
                        }
                    }
                    spec = {
                        replayDeletion = True
                        of = {
                            apiVersion = "aws.platform.upbound.io/v1alpha1"
                            kind = "EKS"
                            resourceSelector.matchControllerRef = True
                        }
                        by = {
                            apiVersion = "aws.platform.upbound.io/v1alpha1"
                            kind = "AWSLBController"
                            resourceSelector.matchControllerRef = True
                        }
                    }
                }
                protectionv1beta1.Usage{
                    metadata = {
                        name = "caas-aws-argocd-awslbcontroller-by-oss"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageAWSLBControllerByOss"
                        }
                    }
                    spec = {
                        replayDeletion = True
                        of = {
                            apiVersion = "aws.platform.upbound.io/v1alpha1"
                            kind = "AWSLBController"
                            resourceSelector.matchControllerRef = True
                        }
                        by = {
                            apiVersion = "observe.platform.upbound.io/v1alpha1"
                            kind = "Oss"
                            resourceSelector.matchControllerRef = True
                        }
                    }
                }
                protectionv1beta1.Usage{
                    metadata = {
                        name = "caas-aws-argocd-awslbcontroller-by-argocdrelease"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageAWSLBControllerByArgocdRelease"
                        }
                    }
                    spec = {
                        replayDeletion = True
                        of = {
                            apiVersion = "aws.platform.upbound.io/v1alpha1"
                            kind = "AWSLBController"
                            resourceSelector.matchControllerRef = True
                        }
                        by = {
                            apiVersion = "helm.m.crossplane.io/v1beta1"
                            kind = "Release"
                            resourceSelector.matchControllerRef = True
                        }
                    }
                }
                protectionv1beta1.Usage{
                    metadata = {
                        name = "caas-aws-argocd-awslbcontroller-by-argocdapplicationset"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageAWSLBControllerByArgocdApplicationSet"
                        }
                    }
                    spec = {
                        replayDeletion = True
                        of = {
                            apiVersion = "aws.platform.upbound.io/v1alpha1"
                            kind = "AWSLBController"
                            resourceSelector.matchControllerRef = True
                        }
                        by = {
                            apiVersion = "kubernetes.m.crossplane.io/v1alpha1"
                            kind = "Object"
                            resourceSelector.matchControllerRef = True
                        }
                    }
                }
            ]
            observedResources: [
                platformawsv1alpha1.Network{
                    metadata = {
                        name = "caas-aws-argocd-network"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Network"
                        }
                    }
                    spec.parameters = {
                        id = "caas-aws-argocd"
                        region = "us-west-2"
                    }
                    status = {
                        vpcId = "vpc-12345678"
                        subnetIds = ["subnet-1", "subnet-2", "subnet-3", "subnet-4"]
                        conditions = [
                            {
                                type: "Ready"
                                status: "True"
                                reason: "Available"
                                lastTransitionTime: "2024-01-01T00:00:00Z"
                            }
                        ]
                    }
                }
                platformawsv1alpha1.EKS{
                    metadata = {
                        name = "caas-aws-argocd-eks"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "EKS"
                        }
                    }
                    spec.parameters = {
                        id = "caas-aws-argocd"
                        region = "us-west-2"
                        nodes = {
                            count = 3
                            instanceType = "t3.small"
                        }
                    }
                    status = {
                        conditions = [
                            {
                                type: "Ready"
                                status: "True"
                                reason: "Available"
                                lastTransitionTime: "2024-01-01T00:00:00Z"
                            }
                        ]
                    }
                }
                platformawsv1alpha1.AWSLBController{
                    metadata = {
                        name = "caas-aws-argocd-lb-controller"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "AWSLBController"
                        }
                    }
                    spec.parameters.region = "us-west-2"
                    status = {
                        conditions = [
                            {
                                type: "Ready"
                                status: "True"
                                reason: "Available"
                                lastTransitionTime: "2024-01-01T00:00:00Z"
                            }
                        ]
                    }
                }
                observev1alpha1.Oss{
                    metadata = {
                        name = "caas-aws-argocd-oss"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Oss"
                        }
                    }
                    spec.parameters.id = "caas-aws-argocd"
                }
                helmmv1beta1.Release{
                    metadata = {
                        name = "caas-aws-argocd-argocd"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "argocdRelease"
                        }
                    }
                    spec.forProvider.chart.name = "argo-cd"
                }
                kubernetesmv1alpha1.Object{
                    metadata = {
                        name = "caas-aws-argocd-applicationset"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "argocdApplicationSet"
                        }
                    }
                    spec.forProvider.manifest = {
                        apiVersion = "argoproj.io/v1alpha1"
                        kind = "ApplicationSet"
                    }
                }
            ]
            compositionPath: "apis/composition.yaml"
            xrPath: "examples/argocd/aws-cluster.yaml"
            xrdPath: "apis/definition.yaml"
            timeoutSeconds: 60
            validate: False
        }
    }
]
items = _items
