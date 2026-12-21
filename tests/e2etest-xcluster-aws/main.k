import models.io.upbound.awsm.v1beta1 as awsmv1beta1
import models.io.upbound.dev.meta.v1alpha1 as metav1alpha1
import models.io.crossplane.pkg.v1 as pkgv1

_items = [
    metav1alpha1.E2ETest{
        metadata.name: "e2etest-xcluster-aws"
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
                        name = "configuration-caas-aws"
                        namespace = "default"
                    }
                    spec.parameters = {
                        cloud = "aws"
                        id = "configuration-caas-aws"
                        region = "us-west-2"
                        version = "1.34"
                        deletionPolicy = "Delete"
                        providerConfigName = "default"
                        # No iam: the provider's role creates the cluster and is its admin
                        # (bootstrapClusterCreatorAdminPermissions); a second access entry
                        # for that role would conflict.
                        nodes = {
                            # Room for the Load Balancer Controller, Flux and the Prometheus stack.
                            count = 3
                            instanceType = "t3.small"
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
            initResources: [
                # Provider family for AWS (workaround for ProviderConfig RBAC)
                pkgv1.Provider{
                    metadata.name = "upbound-provider-family-aws"
                    spec.package = "xpkg.upbound.io/upbound/provider-family-aws:v2.10.0"
                }
            ]
            extraResources: [
                awsmv1beta1.ProviderConfig{
                    metadata = {
                        name = "default"
                        namespace = "default"
                    }
                    spec.credentials = {
                        source = "Upbound"
                        upbound.webIdentity.roleARN = "arn:aws:iam::609897127049:role/solutions-e2e-provider-aws"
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
