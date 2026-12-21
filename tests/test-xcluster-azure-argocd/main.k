import models.io.upbound.dev.meta.v1alpha1 as metav1alpha1
import models.io.upbound.platform.azure.v1alpha1 as platformazurev1alpha1
import models.io.upbound.platform.observe.v1alpha1 as observev1alpha1
import models.io.crossplane.helmm.v1beta1 as helmmv1beta1
import models.io.crossplane.kubernetesm.v1alpha1 as kubernetesmv1alpha1
import models.io.crossplane.protection.v1beta1 as protectionv1beta1

# Every component exists and is ready: the Cluster composes all of them and
# the Usages that order their deletion.
_items = [
    metav1alpha1.CompositionTest{
        metadata.name: "test-xcluster-azure-argocd"
        spec = {
            assertResources: [
                {
                    apiVersion = "caas.upbound.io/v1alpha1"
                    kind = "Cluster"
                    metadata = {
                        name = "caas-azure-argocd"
                        namespace = "default"
                    }
                    spec.parameters = {
                        cloud = "azure"
                        id = "caas-azure-argocd"
                        deletionPolicy = "Delete"
                    }
                    status = {
                        providerConfigName = "caas-azure-argocd"
                        kubeconfigSecretRef = {
                            name = "caas-azure-argocd-aks-akscluster"
                            key = "kubeconfig"
                        }
                    }
                }
                platformazurev1alpha1.Network{
                    metadata = {
                        name = "caas-azure-argocd-network"
                        labels = {
                            "crossplane.io/composite" = "caas-azure-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Network"
                        }
                    }
                    spec.parameters = {
                        id = "caas-azure-argocd"
                        region = "westus"
                        addressRange = "10.1.0.0/16"
                        generalSubnetRange = "10.1.1.0/24"
                        managementPolicies = ["*"]
                        providerConfigName = "default"
                    }
                }
                platformazurev1alpha1.AKS{
                    metadata = {
                        name = "caas-azure-argocd-aks"
                        labels = {
                            "crossplane.io/composite" = "caas-azure-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "AKS"
                        }
                    }
                    spec.parameters = {
                        id = "caas-azure-argocd"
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
                        name = "caas-azure-argocd-oss"
                        labels = {
                            "crossplane.io/composite" = "caas-azure-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Oss"
                        }
                    }
                    spec.parameters = {
                        id = "caas-azure-argocd"
                        managementPolicies = ["*"]
                        operators.prometheus.version = "67.4.0"
                    }
                }
                helmmv1beta1.Release{
                    metadata = {
                        labels = {
                            "crossplane.io/composite" = "caas-azure-argocd"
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
                            name = "caas-azure-argocd"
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
                            "crossplane.io/composite" = "caas-azure-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "argocdApplicationSet"
                        }
                    }
                    spec = {
                        managementPolicies = ["*"]
                        providerConfigRef = {
                            kind = "ProviderConfig"
                            name = "caas-azure-argocd"
                        }
                        forProvider.manifest = {
                            apiVersion = "argoproj.io/v1alpha1"
                            kind = "ApplicationSet"
                            metadata = {
                                name = "caas-azure-argocd"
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
                        name = "caas-azure-argocd-network-by-kubernetescluster"
                        labels = {
                            "crossplane.io/composite" = "caas-azure-argocd"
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
                            resourceSelector.matchLabels = {"crossplane.io/composite" = "caas-azure-argocd"}
                        }
                    }
                }
                protectionv1beta1.Usage{
                    metadata = {
                        name = "caas-azure-argocd-aks-by-oss"
                        labels = {
                            "crossplane.io/composite" = "caas-azure-argocd"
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
                        name = "caas-azure-argocd-aks-by-argocdrelease"
                        labels = {
                            "crossplane.io/composite" = "caas-azure-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageAKSByArgocdRelease"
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
                            apiVersion = "helm.m.crossplane.io/v1beta1"
                            kind = "Release"
                            resourceSelector.matchControllerRef = True
                        }
                    }
                }
                protectionv1beta1.Usage{
                    metadata = {
                        name = "caas-azure-argocd-aks-by-argocdapplicationset"
                        labels = {
                            "crossplane.io/composite" = "caas-azure-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageAKSByArgocdApplicationSet"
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
                            apiVersion = "kubernetes.m.crossplane.io/v1alpha1"
                            kind = "Object"
                            resourceSelector.matchControllerRef = True
                        }
                    }
                }
            ]
            observedResources: [
                platformazurev1alpha1.Network{
                    metadata = {
                        name = "caas-azure-argocd-network"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Network"
                        }
                    }
                    spec.parameters = {
                        id = "caas-azure-argocd"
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
                        name = "caas-azure-argocd-aks"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "AKS"
                        }
                    }
                    spec.parameters = {
                        id = "caas-azure-argocd"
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
                        name = "caas-azure-argocd-oss"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Oss"
                        }
                    }
                    spec.parameters.id = "caas-azure-argocd"
                }
                helmmv1beta1.Release{
                    metadata = {
                        name = "caas-azure-argocd-argocd"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "argocdRelease"
                        }
                    }
                    spec.forProvider.chart.name = "argo-cd"
                }
                kubernetesmv1alpha1.Object{
                    metadata = {
                        name = "caas-azure-argocd-applicationset"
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
            xrPath: "examples/argocd/azure-cluster.yaml"
            xrdPath: "apis/definition.yaml"
            timeoutSeconds: 60
            validate: False
        }
    }
]
items = _items
