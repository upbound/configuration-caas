import file
import models.io.upbound.azurem.v1beta1 as azuremv1beta1
import models.io.upbound.caas.mcp.v1alpha1 as mcpv1alpha1
import models.io.upbound.dev.meta.v1alpha1 as metav1alpha1
import models.io.crossplane.pkg.v1 as pkgv1

# An MCP, an AKS cluster and the Connector that connects the cluster to the
# MCP. Also the e2e test of the Azure Cluster and of XControlPlane.
_items = [
    metav1alpha1.E2ETest{
        metadata.name: "e2etest-xconnector"
        spec = {
            crossplane = {
                version = "2.5.0-up.1"
                autoUpgrade.channel = "None"
            }
            defaultConditions: ["Ready"]
            manifests: [
                mcpv1alpha1.XControlPlane{
                    metadata.name = "configuration-caas-mcp"
                    spec = {
                        parameters = {
                            organizationName = "solutions"
                            spaceHost = "upbound-gcp-us-central-1.space.mxe.upbound.io"
                            groupName = "testing"
                            configuration = "configuration-caas"
                            robotPermission = "owner"
                        }
                        # The Connector reads the token from its own namespace.
                        writeConnectionSecretToRef = {
                            name = "configuration-caas-mcp-kubeconfig"
                            namespace = "default"
                        }
                    }
                }
                {
                    apiVersion = "caas.upbound.io/v1alpha1"
                    kind = "Cluster"
                    metadata = {
                        name = "configuration-caas-azure"
                        namespace = "default"
                    }
                    spec.parameters = {
                        cloud = "azure"
                        id = "configuration-caas-azure"
                        region = "westus"
                        version = "1.34"
                        deletionPolicy = "Delete"
                        providerConfigName = "default"
                        nodes = {
                            count = 2
                            instanceType = "Standard_B2s"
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
                {
                    apiVersion = "mcp.caas.upbound.io/v1alpha1"
                    kind = "Connector"
                    metadata = {
                        name = "configuration-caas-connector"
                        namespace = "default"
                    }
                    spec.parameters = {
                        organizationName = "solutions"
                        controlPlaneName = "configuration-caas-mcp"
                        version = "0.3.5"
                        # The Cluster's helm ProviderConfig (its id).
                        providerConfigName = "configuration-caas-azure"
                        deletionPolicy = "Delete"
                        tokenSecretRef.name = "configuration-caas-mcp-kubeconfig"
                    }
                }
            ]
            initResources: [
                # Provider family for Azure (workaround for ProviderConfig RBAC)
                pkgv1.Provider{
                    metadata.name = "upbound-provider-family-azure"
                    spec.package = "xpkg.upbound.io/upbound/provider-family-azure:v2.8.5"
                }
            ]
            extraResources: [
                azuremv1beta1.ProviderConfig{
                    metadata = {
                        name = "default"
                        namespace = "default"
                    }
                    spec = {
                        credentials.source = "Upbound"
                        clientID = "bcf40abd-283c-494b-b186-03d6c864be51"
                        tenantID = "b9925bc4-8383-4c37-b9d2-fa456d1bb1c7"
                        subscriptionID = "038f2b7c-3265-43b8-8624-c9ad5da610a8"
                    }
                }
                # Bootstrap provider-kubernetes ProviderConfig for the XControlPlane
                {
                    apiVersion = "kubernetes.crossplane.io/v1alpha1"
                    kind = "ProviderConfig"
                    metadata.name = "default"
                    spec.credentials.source = "InjectedIdentity"
                }
                # Upbound token secret for MCP creation
                {
                    apiVersion = "v1"
                    kind = "Secret"
                    metadata = {
                        name = "upbound-token"
                        namespace = "upbound-system"
                    }
                    # The e2e workflow exports the robot token as UP_API_TOKEN.
                    stringData.token = file.read_env("UP_API_TOKEN") or file.read_env("UP_E2E_API_TOKEN")
                }
            ]
            skipDelete: False
            # Installing the AWS, Azure and GCP provider families takes over 10 minutes.
            setupTimeoutSeconds: 1800
            timeoutSeconds: 5400
        }
    }
]
items = _items
