import models.io.upbound.gcpm.v1beta1 as gcpmv1beta1
import models.io.upbound.dev.meta.v1alpha1 as metav1alpha1

_items = [
    metav1alpha1.E2ETest{
        metadata.name: "e2etest-xcluster-gcp"
        spec = {
            crossplane = {
                version = "2.5.0-up.1"
                autoUpgrade.channel = "None"
            }
            defaultConditions: ["Ready"]
            manifests: [
                {
                    apiVersion = "caas.upbound.io/v1alpha1"
                    kind = "Cluster"
                    metadata = {
                        name = "configuration-caas-gcp"
                        namespace = "default"
                    }
                    spec.parameters = {
                        cloud = "gcp"
                        id = "configuration-caas-gcp"
                        region = "us-west2"
                        version = "latest"
                        deletionPolicy = "Delete"
                        providerConfigName = "default"
                        nodes = {
                            # Per zone of the regional cluster.
                            count = 1
                            instanceType = "n1-standard-4"
                        }
                        gitops = {
                            operator = "flux"
                            git = {
                                # Plain Kubernetes objects (the cluster runs no Crossplane), so
                                # the Kustomization becomes Ready and the test proves Flux syncs.
                                url = "https://github.com/upbound/configuration-gitops-flux"
                                path = "./tests/fixtures/flux-sync"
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
            ]
            extraResources: [
                gcpmv1beta1.ProviderConfig{
                    metadata = {
                        name = "default"
                        namespace = "default"
                    }
                    spec = {
                        projectID = "crossplane-playground"
                        credentials = {
                            source = "Upbound"
                            upbound.federation = {
                                providerID = "projects/283222062215/locations/global/workloadIdentityPools/solutions-upbound-oidc-pool/providers/solutions-u5d-oidc-pool"
                                serviceAccount = "solutions-u5d-service-account@crossplane-playground.iam.gserviceaccount.com"
                            }
                        }
                    }
                }
            ]
            skipDelete: False
            # Installing the AWS, Azure and GCP provider families takes over 10 minutes.
            setupTimeoutSeconds: 1800
            timeoutSeconds: 4500
        }
    }
]
items = _items
