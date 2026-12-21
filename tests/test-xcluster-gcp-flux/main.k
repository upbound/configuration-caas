import models.io.upbound.dev.meta.v1alpha1 as metav1alpha1
import models.io.upbound.platform.gcp.v1alpha1 as platformgcpv1alpha1
import models.io.upbound.platform.observe.v1alpha1 as observev1alpha1
import models.io.upbound.platform.gitops.v1alpha1 as gitopsv1alpha1
import models.io.crossplane.protection.v1beta1 as protectionv1beta1

# Every component exists and is ready: the Cluster composes all of them and
# the Usages that order their deletion.
_items = [
    metav1alpha1.CompositionTest{
        metadata.name: "test-xcluster-gcp-flux"
        spec = {
            assertResources: [
                {
                    apiVersion = "caas.upbound.io/v1alpha1"
                    kind = "Cluster"
                    metadata = {
                        name = "caas-gcp-flux"
                        namespace = "default"
                    }
                    spec.parameters = {
                        cloud = "gcp"
                        id = "caas-gcp-flux"
                        deletionPolicy = "Delete"
                    }
                    status = {
                        providerConfigName = "caas-gcp-flux"
                        kubeconfigSecretRef = {
                            name = "caas-gcp-flux-gkecluster"
                            key = "kubeconfig"
                        }
                    }
                }
                platformgcpv1alpha1.Network{
                    metadata = {
                        name = "caas-gcp-flux-network"
                        labels = {
                            "crossplane.io/composite" = "caas-gcp-flux"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Network"
                        }
                    }
                    spec.parameters = {
                        id = "caas-gcp-flux"
                        region = "us-central1"
                        managementPolicies = ["*"]
                        providerConfigName = "default"
                    }
                }
                platformgcpv1alpha1.GKE{
                    metadata = {
                        name = "caas-gcp-flux-gke"
                        labels = {
                            "crossplane.io/composite" = "caas-gcp-flux"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "GKE"
                        }
                    }
                    spec.parameters = {
                        id = "caas-gcp-flux"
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
                        name = "caas-gcp-flux-oss"
                        labels = {
                            "crossplane.io/composite" = "caas-gcp-flux"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Oss"
                        }
                    }
                    spec.parameters = {
                        id = "caas-gcp-flux"
                        managementPolicies = ["*"]
                        operators.prometheus.version = "67.4.0"
                    }
                }
                gitopsv1alpha1.Flux{
                    metadata = {
                        name = "caas-gcp-flux-flux"
                        labels = {
                            "crossplane.io/composite" = "caas-gcp-flux"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Flux"
                        }
                    }
                    spec.parameters = {
                        managementPolicies = ["*"]
                        providerConfigName = "caas-gcp-flux"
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
                        name = "caas-gcp-flux-network-by-kubernetescluster"
                        labels = {
                            "crossplane.io/composite" = "caas-gcp-flux"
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
                            resourceSelector.matchLabels = {"crossplane.io/composite" = "caas-gcp-flux"}
                        }
                    }
                }
                protectionv1beta1.Usage{
                    metadata = {
                        name = "caas-gcp-flux-gke-by-oss"
                        labels = {
                            "crossplane.io/composite" = "caas-gcp-flux"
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
                        name = "caas-gcp-flux-gke-by-flux"
                        labels = {
                            "crossplane.io/composite" = "caas-gcp-flux"
                        }
                        annotations = {
                            "crossplane.io/composition-resource-name" = "usageGKEByFlux"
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
                            apiVersion = "gitops.platform.upbound.io/v1alpha1"
                            kind = "Flux"
                            resourceSelector.matchControllerRef = True
                        }
                    }
                }
            ]
            observedResources: [
                platformgcpv1alpha1.Network{
                    metadata = {
                        name = "caas-gcp-flux-network"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Network"
                        }
                    }
                    spec.parameters = {
                        id = "caas-gcp-flux"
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
                        name = "caas-gcp-flux-gke"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "GKE"
                        }
                    }
                    spec.parameters = {
                        id = "caas-gcp-flux"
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
                        name = "caas-gcp-flux-oss"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Oss"
                        }
                    }
                    spec.parameters.id = "caas-gcp-flux"
                }
                gitopsv1alpha1.Flux{
                    metadata = {
                        name = "caas-gcp-flux-flux"
                        namespace = "default"
                        annotations = {
                            "crossplane.io/composition-resource-name" = "Flux"
                        }
                    }
                    spec.parameters = {
                        providerConfigName = "caas-gcp-flux"
                        source.git = {
                            url = "https://github.com/upbound/configuration-gitops-flux"
                            ref.name = "refs/heads/main"
                        }
                    }
                }
            ]
            compositionPath: "apis/composition.yaml"
            xrPath: "examples/flux/gcp-cluster.yaml"
            xrdPath: "apis/definition.yaml"
            timeoutSeconds: 60
            validate: False
        }
    }
]
items = _items
