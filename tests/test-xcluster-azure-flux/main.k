import models.io.upbound.dev.meta.v1alpha1 as metav1alpha1
import models.io.upbound.platform.azure.v1alpha1 as platformazurev1alpha1
import models.io.upbound.platform.observe.v1alpha1 as observev1alpha1
import models.io.upbound.platform.gitops.v1alpha1 as gitopsv1alpha1
import models.io.crossplane.protection.v1beta1 as protectionv1beta1

# Every component exists and is ready: the Cluster composes all of them and
# the Usages that order their deletion.
_items = [
    metav1alpha1.CompositionTest{
        metadata.name: "test-xcluster-azure-flux"
        spec = {
            assertResources: [
                {
                    apiVersion = "caas.upbound.io/v1alpha1"
                    kind = "Cluster"
                    metadata = {
                        name = "caas-azure-flux"
                        namespace = "default"
                    }
                    spec.parameters = {
                        cloud = "azure"
                        id = "caas-azure-flux"
                        deletionPolicy = "Delete"
                    }
                    status = {
                        providerConfigName = "caas-azure-flux"
                        kubeconfigSecretRef = {
                            name = "caas-azure-flux-aks-akscluster"
                            key = "kubeconfig"
                        }
                    }
                }
                platformazurev1alpha1.Network{
                    metadata = {
                        name = "caas-azure-flux-network"
                        labels = {
                            "crossplane.io/composite" = "caas-azure-flux"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Network"
                        }
                    }
                    spec.parameters = {
                        id = "caas-azure-flux"
                        region = "westus"
                        addressRange = "10.1.0.0/16"
                        generalSubnetRange = "10.1.1.0/24"
                        managementPolicies = ["*"]
                        providerConfigName = "default"
                    }
                }
                platformazurev1alpha1.AKS{
                    metadata = {
                        name = "caas-azure-flux-aks"
                        labels = {
                            "crossplane.io/composite" = "caas-azure-flux"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "AKS"
                        }
                    }
                    spec.parameters = {
                        id = "caas-azure-flux"
                        region = "westus"
                        managementPolicies = ["*"]
                        providerConfigName = "default"
                        version = "1.34"
                        nodes = {
                            count = 3
                            instanceType = "Standard_B2s"
                        }
                    }
                }
                observev1alpha1.Oss{
                    metadata = {
                        name = "caas-azure-flux-oss"
                        labels = {
                            "crossplane.io/composite" = "caas-azure-flux"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Oss"
                        }
                    }
                    spec.parameters = {
                        id = "caas-azure-flux"
                        managementPolicies = ["*"]
                        operators.prometheus.version = "67.4.0"
                    }
                }
                gitopsv1alpha1.Flux{
                    metadata = {
                        name = "caas-azure-flux-flux"
                        labels = {
                            "crossplane.io/composite" = "caas-azure-flux"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Flux"
                        }
                    }
                    spec.parameters = {
                        managementPolicies = ["*"]
                        providerConfigName = "caas-azure-flux"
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
                        name = "caas-azure-flux-network-by-kubernetescluster"
                        labels = {
                            "crossplane.io/composite" = "caas-azure-flux"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageNetworkByKubernetesCluster"
                        }
                    }
                    spec = {
                        replayDeletion = True
                        of = {
                            apiVersion = "azure.platform.upbound.io/v1alpha1"
                            kind = "Network"
                            resourceSelector.matchControllerRef = True
                        }
                        by = {
                            apiVersion = "containerservice.azure.m.upbound.io/v1beta1"
                            kind = "KubernetesCluster"
                            resourceSelector.matchLabels = {"crossplane.io/composite" = "caas-azure-flux"}
                        }
                    }
                }
                protectionv1beta1.Usage{
                    metadata = {
                        name = "caas-azure-flux-aks-by-oss"
                        labels = {
                            "crossplane.io/composite" = "caas-azure-flux"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageAKSByOss"
                        }
                    }
                    spec = {
                        replayDeletion = True
                        of = {
                            apiVersion = "azure.platform.upbound.io/v1alpha1"
                            kind = "AKS"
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
                        name = "caas-azure-flux-aks-by-flux"
                        labels = {
                            "crossplane.io/composite" = "caas-azure-flux"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageAKSByFlux"
                        }
                    }
                    spec = {
                        replayDeletion = True
                        of = {
                            apiVersion = "azure.platform.upbound.io/v1alpha1"
                            kind = "AKS"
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
                platformazurev1alpha1.Network{
                    metadata = {
                        name = "caas-azure-flux-network"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Network"
                        }
                    }
                    spec.parameters = {
                        id = "caas-azure-flux"
                        region = "westus"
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
                platformazurev1alpha1.AKS{
                    metadata = {
                        name = "caas-azure-flux-aks"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "AKS"
                        }
                    }
                    spec.parameters = {
                        id = "caas-azure-flux"
                        region = "westus"
                        nodes = {
                            count = 3
                            instanceType = "Standard_B2s"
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
                observev1alpha1.Oss{
                    metadata = {
                        name = "caas-azure-flux-oss"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Oss"
                        }
                    }
                    spec.parameters.id = "caas-azure-flux"
                }
                gitopsv1alpha1.Flux{
                    metadata = {
                        name = "caas-azure-flux-flux"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Flux"
                        }
                    }
                    spec.parameters = {
                        providerConfigName = "caas-azure-flux"
                        source.git = {
                            url = "https://github.com/upbound/configuration-gitops-flux"
                            ref.name = "refs/heads/main"
                        }
                    }
                }
            ]
            compositionPath: "apis/composition.yaml"
            xrPath: "examples/flux/azure-cluster.yaml"
            xrdPath: "apis/definition.yaml"
            timeoutSeconds: 60
            validate: False
        }
    }
]
items = _items
