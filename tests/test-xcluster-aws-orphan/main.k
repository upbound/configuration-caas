import models.io.upbound.dev.meta.v1alpha1 as metav1alpha1
import models.io.upbound.platform.aws.v1alpha1 as platformawsv1alpha1

_orphan = ["Create", "Observe", "Update", "LateInitialize"]

# A new Cluster: only the network and the cluster. deletionPolicy Orphan keeps
# Delete out of their managementPolicies, and the subnets use the region's zones.
_items = [
    metav1alpha1.CompositionTest{
        metadata.name: "test-xcluster-aws-orphan"
        spec = {
            xr = {
                apiVersion = "caas.upbound.io/v1alpha1"
                kind = "Cluster"
                metadata = {
                    name = "caas-aws-orphan"
                    namespace = "team-a"
                }
                spec.parameters = {
                    cloud = "aws"
                    id = "caas-aws-orphan"
                    region = "us-west-1"
                    deletionPolicy = "Orphan"
                    providerConfigName = "team-a"
                    nodes = {
                        count = 2
                        instanceType = "t3.medium"
                    }
                    gitops = {
                        operator = "flux"
                        git = {
                            url = "https://github.com/upbound/configuration-gitops-flux"
                            ref.name = "refs/heads/main"
                        }
                    }
                    operators = {
                        prometheus.version = "67.4.0"
                        flux.version = "2.16.4"
                        fluxSync.version = "1.13.4"
                    }
                }
            }
            assertResources: [
                {
                    apiVersion = "caas.upbound.io/v1alpha1"
                    kind = "Cluster"
                    metadata = {
                        name = "caas-aws-orphan"
                        namespace = "team-a"
                    }
                    status = {
                        providerConfigName = "caas-aws-orphan"
                        kubeconfigSecretRef = {
                            name = "caas-aws-orphan-ekscluster"
                            key = "kubeconfig"
                        }
                    }
                }
                platformawsv1alpha1.Network{
                    metadata = {
                        name = "caas-aws-orphan-network"
                        namespace = "team-a"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Network"
                        }
                    }
                    spec.parameters = {
                        id = "caas-aws-orphan"
                        region = "us-west-1"
                        managementPolicies = _orphan
                        providerConfigName = "team-a"
                        subnets = [
                            {availabilityZone = "us-west-1b", type = "public", cidrBlock = "192.168.0.0/18"}
                            {availabilityZone = "us-west-1c", type = "public", cidrBlock = "192.168.64.0/18"}
                            {availabilityZone = "us-west-1b", type = "private", cidrBlock = "192.168.128.0/18"}
                            {availabilityZone = "us-west-1c", type = "private", cidrBlock = "192.168.192.0/18"}
                        ]
                    }
                }
                {
                    apiVersion = "aws.platform.upbound.io/v1alpha1"
                    kind = "EKS"
                    metadata = {
                        name = "caas-aws-orphan-eks"
                        namespace = "team-a"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "EKS"
                        }
                    }
                    spec.parameters = {
                        id = "caas-aws-orphan"
                        region = "us-west-1"
                        managementPolicies = _orphan
                        providerConfigName = "team-a"
                        nodes = {
                            count = 2
                            instanceType = "t3.medium"
                        }
                    }
                }
            ]
            compositionPath: "apis/composition.yaml"
            xrdPath: "apis/definition.yaml"
            timeoutSeconds: 60
            validate: False
        }
    }
]
items = _items
