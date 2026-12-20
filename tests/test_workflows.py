"""Check security-critical workflow contracts in addition to actionlint parsing."""
from pathlib import Path
import re
import unittest


class Workflows(unittest.TestCase):
    folder = Path(".github/workflows")
    flows = {c: Path(f".github/workflows/{c}-oidc.yml").read_text() for c in ["aws", "azure", "gcp"]}

    def test_credentials_not_available_on_pull_requests(self):
        for path in self.folder.glob("*.yml"):
            if "pull_request" in path.read_text():
                self.assertNotIn("id-token:", path.read_text())

    def test_actions_pinned(self):
        for path in self.folder.glob("*.yml"):
            for use in re.findall(r"uses: (\S+)", path.read_text()):
                self.assertRegex(use, r"^[\w/-]+@[a-f0-9]{40}$")

    def test_cloud_scoped_environments(self):
        for c, flow in self.flows.items():
            self.assertIn("environment: "+c+"-${{ inputs.stage }}", flow)
            self.assertIn("options: [dev, prod]", flow)

    def test_dispatch_only(self):
        for flow in self.flows.values():
            triggers = flow.split("on:\n", 1)[1].split("permissions:", 1)[0]
            self.assertEqual(re.findall(r"^  (\w+):", triggers, re.M), ["workflow_dispatch"])
            self.assertIn("github.ref == 'refs/heads/main'", flow)

    def test_minimal_permissions(self):
        for flow in self.flows.values():
            self.assertIn("permissions: {}", flow)
            self.assertIn("id-token: write", flow)
            self.assertNotIn("actions/checkout", flow)
            self.assertNotIn("secrets.", flow)

    def test_exact_audiences(self):
        for c, aud in [("aws", "sts.amazonaws.com"), ("azure", "api://AzureADTokenExchange"),
                       ("gcp", "https://iam.googleapis.com/${{ vars.GCP_PROVIDER }}")]:
            self.assertIn("audience: "+aud+"\n", self.flows[c])

    def test_no_static_cloud_keys(self):
        for flow in self.flows.values():
            for key in ["credentials_json:", "aws-secret-access-key:", "creds:", "client-secret:"]:
                self.assertNotIn(key, flow)

    def test_claim_probe_uses_non_cloud_audience(self):
        text = (self.folder/"inspect.yml").read_text()
        self.assertIn("https://example.invalid/oidc-inspection", text)
        self.assertNotIn("actions/checkout", text)

    def test_gcp_workflow_path(self):
        source = Path("terraform/gcp/main.tf").read_text()
        self.assertIn("/.github/workflows/gcp-oidc.yml@refs/heads/main", source)
        self.assertIn("assertion.event_name == 'workflow_dispatch'", source)
