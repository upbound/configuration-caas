import models.io.upbound.dev.meta.v1alpha1 as metav1alpha1
import models.io.upbound.platform.aws.v1alpha1 as platformawsv1alpha1
import models.io.upbound.platform.observe.v1alpha1 as observev1alpha1
import models.io.upbound.platform.gitops.v1alpha1 as gitopsv1alpha1
import models.io.crossplane.protection.v1beta1 as protectionv1beta1

# Every component exists and is ready: the Cluster composes all of them and
# the Usages that order their deletion.
_items = [
    metav1alpha1.CompositionTest{
        metadata.name: "test-xcluster-aws-flux"
        spec = {
            assertResources: [
                {
                    apiVersion = "caas.upbound.io/v1alpha1"
                    kind = "Cluster"
                    metadata = {
                        name = "caas-aws-flux"
                        namespace = "default"
                    }
                    spec.parameters = {
                        cloud = "aws"
                        id = "caas-aws-flux"
                        deletionPolicy = "Delete"
                    }
                    status = {
                        providerConfigName = "caas-aws-flux"
                        kubeconfigSecretRef = {
                            name = "caas-aws-flux-ekscluster"
                            key = "kubeconfig"
                        }
                        subnetIds = ["subnet-1", "subnet-2", "subnet-3", "subnet-4"]
                    }
                }
                platformawsv1alpha1.Network{
                    metadata = {
                        name = "caas-aws-flux-network"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-flux"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Network"
                        }
                    }
                    spec.parameters = {
                        id = "caas-aws-flux"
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
                        name = "caas-aws-flux-eks"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-flux"
                            "platform.upbound.io/deletion-ordering" = "enabled"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "EKS"
                        }
                    }
                    spec.parameters = {
                        id = "caas-aws-flux"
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
                        name = "caas-aws-flux-lb-controller"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-flux"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "AWSLBController"
                        }
                    }
                    spec.parameters = {
                        managementPolicies = ["*"]
                        providerConfigName = "default"
                        region = "us-west-2"
                        helm.providerConfigName = "caas-aws-flux"
                        clusterNameSelector.matchLabels = {
                            "crossplane.io/composite" = "caas-aws-flux"
                        }
                        vpcId = "vpc-12345678"
                    }
                }
                observev1alpha1.Oss{
                    metadata = {
                        name = "caas-aws-flux-oss"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-flux"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Oss"
                        }
                    }
                    spec.parameters = {
                        id = "caas-aws-flux"
                        managementPolicies = ["*"]
                        operators.prometheus.version = "67.4.0"
                    }
                }
                gitopsv1alpha1.Flux{
                    metadata = {
                        name = "caas-aws-flux-flux"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-flux"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Flux"
                        }
                    }
                    spec.parameters = {
                        managementPolicies = ["*"]
                        providerConfigName = "caas-aws-flux"
                        operators = {
                            flux.version = "2.16.4"
                            fluxSync.version = "1.13.4"
                        }
                        source.git = {
                            url = "https://github.com/upbound/configuration-gitops-flux"
                            path = "./tests/fixtures/flux-sync"
                            ref.name = "refs/heads/main"
                        }
                    }
                }
                protectionv1beta1.Usage{
                    metadata = {
                        name = "caas-aws-flux-network-by-kubernetescluster"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-flux"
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
                            resourceSelector.matchLabels = {"crossplane.io/composite" = "caas-aws-flux"}
                        }
                    }
                }
                protectionv1beta1.Usage{
                    metadata = {
                        name = "caas-aws-flux-eks-by-oss"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-flux"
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
                        name = "caas-aws-flux-eks-by-flux"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-flux"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageEKSByFlux"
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
                            apiVersion = "gitops.platform.upbound.io/v1alpha1"
                            kind = "Flux"
                            resourceSelector.matchControllerRef = True
                        }
                    }
                }
                protectionv1beta1.Usage{
                    metadata = {
                        name = "caas-aws-flux-eks-by-awslbcontroller"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-flux"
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
                        name = "caas-aws-flux-awslbcontroller-by-oss"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-flux"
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
                        name = "caas-aws-flux-awslbcontroller-by-flux"
                        labels = {
                            "crossplane.io/composite" = "caas-aws-flux"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageAWSLBControllerByFlux"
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
                            apiVersion = "gitops.platform.upbound.io/v1alpha1"
                            kind = "Flux"
                            resourceSelector.matchControllerRef = True
                        }
                    }
                }
            ]
            observedResources: [
                platformawsv1alpha1.Network{
                    metadata = {
                        name = "caas-aws-flux-network"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Network"
                        }
                    }
                    spec.parameters = {
                        id = "caas-aws-flux"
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
                        name = "caas-aws-flux-eks"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "EKS"
                        }
                    }
                    spec.parameters = {
                        id = "caas-aws-flux"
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
                        name = "caas-aws-flux-lb-controller"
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
                        name = "caas-aws-flux-oss"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Oss"
                        }
                    }
                    spec.parameters.id = "caas-aws-flux"
                }
                gitopsv1alpha1.Flux{
                    metadata = {
                        name = "caas-aws-flux-flux"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Flux"
                        }
                    }
                    spec.parameters = {
                        providerConfigName = "caas-aws-flux"
                        source.git = {
                            url = "https://github.com/upbound/configuration-gitops-flux"
                            ref.name = "refs/heads/main"
                        }
                    }
                }
            ]
            compositionPath: "apis/composition.yaml"
            xrPath: "examples/flux/aws-cluster.yaml"
            xrdPath: "apis/definition.yaml"
            timeoutSeconds: 60
            validate: False
        }
    }
]
items = _items
