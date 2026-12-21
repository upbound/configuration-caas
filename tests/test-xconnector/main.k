import models.io.upbound.dev.meta.v1alpha1 as metav1alpha1
import models.io.crossplane.helmm.v1beta1 as helmmv1beta1

_release = lambda managementPolicies: [str] -> any {
    helmmv1beta1.Release{
        metadata = {
            namespace = "default"
            labels = {
                "crossplane.io/composite" = "caas-aws-flux"
            }
            annotations = {
                "crossplane.io/composition-resource-name" = "mcp-connector"
            }
        }
        spec = {
            managementPolicies = managementPolicies
            providerConfigRef = {
                kind = "ProviderConfig"
                name = "caas-aws-flux"
            }
            forProvider = {
                namespace = "kube-system"
                chart = {
                    name = "mcp-connector"
                    version = "0.3.5"
                    url = "https://charts.upbound.io/beta/mcp-connector-0.3.5.tgz"
                }
                # The token Secret is read from the Release's namespace.
                set = [{
                    name = "mcp.token"
                    valueFrom.secretKeyRef = {
                        key = "token"
                        name = "caas-kubeconfig"
                        optional = False
                    }
                }]
                values = {
                    mcp = {
                        host = "https://proxy.upbound.io"
                        account = "upbound"
                        name = "caas"
                        namespace = "caas-aws-flux"
                    }
                    image.tag = "v0.3.5"
                }
            }
        }
    }
}

_items = [
    metav1alpha1.CompositionTest{
        metadata.name: "test-mcp-connector"
        spec = {
            assertResources: [
                {
                    apiVersion = "mcp.caas.upbound.io/v1alpha1"
                    kind = "Connector"
                    metadata = {
                        name = "caas-aws-flux"
                        namespace = "default"
                    }
                }
                _release(["*"])
            ]
            compositionPath: "apis/upbound/mcp-connector/composition.yaml"
            xrPath: "examples/upbound-mcp-connector.yaml"
            xrdPath: "apis/upbound/mcp-connector/definition.yaml"
            timeoutSeconds: 60
            validate: False
        }
    }
    # deletionPolicy Orphan leaves mcp-connector installed: no Delete.
    metav1alpha1.CompositionTest{
        metadata.name: "test-mcp-connector-orphan"
        spec = {
            xr = {
                apiVersion = "mcp.caas.upbound.io/v1alpha1"
                kind = "Connector"
                metadata = {
                    name = "caas-aws-flux"
                    namespace = "default"
                }
                spec.parameters = {
                    organizationName = "upbound"
                    controlPlaneName = "caas"
                    version = "0.3.5"
                    providerConfigName = "caas-aws-flux"
                    deletionPolicy = "Orphan"
                    tokenSecretRef.name = "caas-kubeconfig"
                }
            }
            assertResources: [
                _release(["Create", "Observe", "Update", "LateInitialize"])
            ]
            compositionPath: "apis/upbound/mcp-connector/composition.yaml"
            xrdPath: "apis/upbound/mcp-connector/definition.yaml"
            timeoutSeconds: 60
            validate: False
        }
    }
]
items = _items
