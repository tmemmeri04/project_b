"""Shared frozen data/metrics for the isolated experiment; no project mutations."""
from pathlib import Path
import json
import os
import sys
os.environ.setdefault('OMP_NUM_THREADS', '1')
os.environ.setdefault('OPENBLAS_NUM_THREADS', '1')
ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT / 'vendor'))
import numpy as np
import pandas as pd

DATA = pd.read_csv(ROOT / 'data_with_ids.csv').sort_values('row_id').reset_index(drop=True)
VARIABLES = ['NDVI', 'albedo', 'Bareafrac', 'Bheight', 'elevation', 'waterfrac']

def fold_vector(filename, rows=None, outer=None):
    frame = pd.read_csv(ROOT / filename)
    if outer is not None:
        frame = frame[frame.outer_fold == outer]
    column = 'inner_fold' if 'inner_fold' in frame else 'fold'
    lookup = dict(zip(frame.row_id, frame[column]))
    ids = DATA.row_id.to_numpy() if rows is None else DATA.row_id.to_numpy()[rows]
    return np.array([lookup[int(i)] for i in ids])

def score_predictions(predictions):
    p = pd.DataFrame(predictions)
    fold_rows = []
    for (family, response, fold), f in p.groupby(['family','response','fold']):
        err = f.observed.to_numpy() - f.prediction.to_numpy()
        fold_rows.append(dict(family=family,response=response,fold=fold,
            MAE=float(np.abs(err).mean()), rMAE=float(np.abs(err).mean()/f.training_sd.iloc[0]),
            RMSE=float(np.sqrt((err**2).mean())), bias=float(err.mean()),
            training_adj_R2=float(f.training_adj_R2.iloc[0]),
            median_MAE=float(np.abs(f.observed-f.baseline_median).mean()),
            n_parameters=float(f.n_parameters.iloc[0]) if 'n_parameters' in f else np.nan))
    folds = pd.DataFrame(fold_rows)
    summary=[]
    for (family,response), f in folds.groupby(['family','response']):
        raw=p[(p.family==family)&(p.response==response)]
        summary.append(dict(family=family,response=response,mean_rMAE=f.rMAE.mean(),
            sd_rMAE=f.rMAE.std(ddof=1), MAE=f.MAE.mean(),RMSE=np.sqrt((f.RMSE**2).mean()),
            mean_training_adj_R2=f.training_adj_R2.mean(),sd_training_adj_R2=f.training_adj_R2.std(ddof=1),
            MAE_reduction_vs_median_pct=100*(1-f.MAE.mean()/f.median_MAE.mean()),
            pooled_validation_R2=1-((raw.observed-raw.prediction)**2).sum()/((raw.observed-raw.observed.mean())**2).sum(),
            mean_n_parameters=f.n_parameters.mean()))
    return folds,pd.DataFrame(summary)

def save_json(path,obj):
    Path(path).write_text(json.dumps(obj,indent=2,default=lambda x:x.item() if hasattr(x,'item') else str(x)),encoding='utf-8')
