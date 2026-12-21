import models.io.upbound.dev.meta.v1alpha1 as metav1alpha1
import models.io.upbound.platform.gcp.v1alpha1 as platformgcpv1alpha1
import models.io.upbound.platform.observe.v1alpha1 as observev1alpha1
import models.io.crossplane.helmm.v1beta1 as helmmv1beta1
import models.io.crossplane.kubernetesm.v1alpha1 as kubernetesmv1alpha1
import models.io.crossplane.protection.v1beta1 as protectionv1beta1

# Every component exists and is ready: the Cluster composes all of them and
# the Usages that order their deletion.
_items = [
    metav1alpha1.CompositionTest{
        metadata.name: "test-xcluster-gcp-argocd"
        spec = {
            assertResources: [
                {
                    apiVersion = "caas.upbound.io/v1alpha1"
                    kind = "Cluster"
                    metadata = {
                        name = "caas-gcp-argocd"
                        namespace = "default"
                    }
                    spec.parameters = {
                        cloud = "gcp"
                        id = "caas-gcp-argocd"
                        deletionPolicy = "Delete"
                    }
                    status = {
                        providerConfigName = "caas-gcp-argocd"
                        kubeconfigSecretRef = {
                            name = "caas-gcp-argocd-gkecluster"
                            key = "kubeconfig"
                        }
                    }
                }
                platformgcpv1alpha1.Network{
                    metadata = {
                        name = "caas-gcp-argocd-network"
                        labels = {
                            "crossplane.io/composite" = "caas-gcp-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Network"
                        }
                    }
                    spec.parameters = {
                        id = "caas-gcp-argocd"
                        region = "us-central1"
                        managementPolicies = ["*"]
                        providerConfigName = "default"
                    }
                }
                platformgcpv1alpha1.GKE{
                    metadata = {
                        name = "caas-gcp-argocd-gke"
                        labels = {
                            "crossplane.io/composite" = "caas-gcp-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "GKE"
                        }
                    }
                    spec.parameters = {
                        id = "caas-gcp-argocd"
                        region = "us-central1"
                        managementPolicies = ["*"]
                        providerConfigName = "default"
                        version = "1.34"
                        nodes = {
                            count = 3
                            instanceType = "n1-standard-4"
                        }
                    }
                }
                observev1alpha1.Oss{
                    metadata = {
                        name = "caas-gcp-argocd-oss"
                        labels = {
                            "crossplane.io/composite" = "caas-gcp-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Oss"
                        }
                    }
                    spec.parameters = {
                        id = "caas-gcp-argocd"
                        managementPolicies = ["*"]
                        operators.prometheus.version = "67.4.0"
                    }
                }
                helmmv1beta1.Release{
                    metadata = {
                        labels = {
                            "crossplane.io/composite" = "caas-gcp-argocd"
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
                            name = "caas-gcp-argocd"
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
                            "crossplane.io/composite" = "caas-gcp-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "argocdApplicationSet"
                        }
                    }
                    spec = {
                        managementPolicies = ["*"]
                        providerConfigRef = {
                            kind = "ProviderConfig"
                            name = "caas-gcp-argocd"
                        }
                        forProvider.manifest = {
                            apiVersion = "argoproj.io/v1alpha1"
                            kind = "ApplicationSet"
                            metadata = {
                                name = "caas-gcp-argocd"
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
                        name = "caas-gcp-argocd-network-by-kubernetescluster"
                        labels = {
                            "crossplane.io/composite" = "caas-gcp-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageNetworkByKubernetesCluster"
                        }
                    }
                    spec = {
                        replayDeletion = True
                        of = {
                            apiVersion = "gcp.platform.upbound.io/v1alpha1"
                            kind = "Network"
                            resourceSelector.matchControllerRef = True
                        }
                        by = {
                            apiVersion = "container.gcp.m.upbound.io/v1beta1"
                            kind = "Cluster"
                            resourceSelector.matchLabels = {"crossplane.io/composite" = "caas-gcp-argocd"}
                        }
                    }
                }
                protectionv1beta1.Usage{
                    metadata = {
                        name = "caas-gcp-argocd-gke-by-oss"
                        labels = {
                            "crossplane.io/composite" = "caas-gcp-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageGKEByOss"
                        }
                    }
                    spec = {
                        replayDeletion = True
                        of = {
                            apiVersion = "gcp.platform.upbound.io/v1alpha1"
                            kind = "GKE"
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
                        name = "caas-gcp-argocd-gke-by-argocdrelease"
                        labels = {
                            "crossplane.io/composite" = "caas-gcp-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageGKEByArgocdRelease"
                        }
                    }
                    spec = {
                        replayDeletion = True
                        of = {
                            apiVersion = "gcp.platform.upbound.io/v1alpha1"
                            kind = "GKE"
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
                        name = "caas-gcp-argocd-gke-by-argocdapplicationset"
                        labels = {
                            "crossplane.io/composite" = "caas-gcp-argocd"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageGKEByArgocdApplicationSet"
                        }
                    }
                    spec = {
                        replayDeletion = True
                        of = {
                            apiVersion = "gcp.platform.upbound.io/v1alpha1"
                            kind = "GKE"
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
                platformgcpv1alpha1.Network{
                    metadata = {
                        name = "caas-gcp-argocd-network"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Network"
                        }
                    }
                    spec.parameters = {
                        id = "caas-gcp-argocd"
                        region = "us-central1"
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
                platformgcpv1alpha1.GKE{
                    metadata = {
                        name = "caas-gcp-argocd-gke"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "GKE"
                        }
                    }
                    spec.parameters = {
                        id = "caas-gcp-argocd"
                        region = "us-central1"
                        nodes = {
                            count = 3
                            instanceType = "n1-standard-4"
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
                        name = "caas-gcp-argocd-oss"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Oss"
                        }
                    }
                    spec.parameters.id = "caas-gcp-argocd"
                }
                helmmv1beta1.Release{
                    metadata = {
                        name = "caas-gcp-argocd-argocd"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "argocdRelease"
                        }
                    }
                    spec.forProvider.chart.name = "argo-cd"
                }
                kubernetesmv1alpha1.Object{
                    metadata = {
                        name = "caas-gcp-argocd-applicationset"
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
            xrPath: "examples/argocd/gcp-cluster.yaml"
            xrdPath: "apis/definition.yaml"
            timeoutSeconds: 60
            validate: False
        }
    }
]
items = _items
