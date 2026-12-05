from pathlib import Path
import ast

ROOT = Path(__file__).resolve().parents[1]


def test_python_parse():
    for name in ("models.py", "routers/analysis.py", "utils/pipeline.py",
                 "utils/snpeff.py", "utils/report_generator.py", "utils/validators.py"):
        ast.parse((ROOT / name).read_text(encoding="utf-8"))


def test_four_status_and_partial_contract():
    models = (ROOT / "models.py").read_text(encoding="utf-8")
    analysis = (ROOT / "routers/analysis.py").read_text(encoding="utf-8")
    pipeline = (ROOT / "utils/pipeline.py").read_text(encoding="utf-8")
    snpeff = (ROOT / "utils/snpeff.py").read_text(encoding="utf-8")
    report = (ROOT / "utils/report_generator.py").read_text(encoding="utf-8")
    tree = ast.parse(models)
    status = next(n for n in tree.body if isinstance(n, ast.ClassDef) and n.name == "RunStatus")
    assert {n.targets[0].id for n in status.body if isinstance(n, ast.Assign)} == {"PENDING", "RUNNING", "COMPLETED", "FAILED"}
    assert '@router.post("/{run_id}/cancel"' not in analysis
    assert "PipelineCancelled" not in pipeline
    assert "check_cancelled" not in snpeff
    assert '"summary_metrics": summary_metrics' in analysis
    assert '_require_terminal_with_artifact(run, run_id)' in analysis
    assert "models.AnnotationStatus.SKIPPED" in pipeline
    assert 'run_status != "COMPLETED"' in report
    assert '"CANCELLED"' not in report


def test_two_layer_labels():
    source = (ROOT / "utils/validators.py").read_text(encoding="utf-8")
    assert "Lapis 3" not in source
    assert "Lapis 2" in source
    assert "karakter kualitas" in source
    assert "jumlah reads" in source
