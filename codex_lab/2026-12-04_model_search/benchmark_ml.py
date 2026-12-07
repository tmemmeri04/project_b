"""Nested flexible-model benchmarks, kept separate from assignment-style OLS."""
from common import *
import warnings, pickle
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import StandardScaler, SplineTransformer
from sklearn.linear_model import Ridge, QuantileRegressor, HuberRegressor
from sklearn.svm import SVR
from sklearn.kernel_ridge import KernelRidge
from sklearn.ensemble import ExtraTreesRegressor, RandomForestRegressor, HistGradientBoostingRegressor
from threadpoolctl import threadpool_limits
threadpool_limits(limits=1)
OUT=ROOT/'flexible_benchmarks';OUT.mkdir(exist_ok=True)
raw=DATA[VARIABLES].to_numpy(float)
engineered=np.column_stack([raw,raw**2,
    np.sqrt(DATA.Bareafrac),np.log1p(DATA.Bheight),np.arcsinh(DATA.Bheight),
    np.log1p(DATA.elevation),np.sqrt(DATA.waterfrac),(DATA.waterfrac>0).astype(float),
    DATA.NDVI*np.sqrt(DATA.waterfrac),DATA.albedo*DATA.Bareafrac,
    DATA.NDVI*DATA.elevation])
VIEWS={'raw':raw,'engineered':engineered,'spline':raw}
CANDIDATES=[]
def add(family,view,**params):
    CANDIDATES.append(dict(family=family,view=view,params=params))
for view in VIEWS:
    for alpha in [.01,.1,1,10,100]:add('ridge',view,alpha=alpha)
    for alpha in [0,.005,.02,.08]:add('median_regression',view,alpha=alpha)
for C in [.3,3,30]:
    for gamma in [.03,.3,3]:
        for epsilon in [.05,.15]:add('SVR','raw',C=C,gamma=gamma,epsilon=epsilon)
for alpha in [.01,.1,1]:
    for gamma in [.03,.3,3]:add('kernel_ridge','raw',alpha=alpha,gamma=gamma)
for leaf in [3,8,16]:
    for mf in [.8,1.]:add('extra_trees','raw',min_samples_leaf=leaf,max_features=mf)
for leaf in [4,12]:
    for mf in [.8,1.]:add('random_forest','raw',min_samples_leaf=leaf,max_features=mf)
for loss in ['squared_error','absolute_error']:
    for leaves in [3,7]:
        for reg in [1,10]:add('boosting','raw',loss=loss,max_leaf_nodes=leaves,l2_regularization=reg)
for view in ['raw','engineered']:add('Huber','view_placeholder' if False else view,epsilon=1.35,alpha=.01)

def make_model(candidate):
    family=candidate['family'];p=candidate['params']
    if family=='ridge':estimator=Ridge(**p)
    elif family=='median_regression':estimator=QuantileRegressor(quantile=.5,solver='highs',**p)
    elif family=='SVR':estimator=SVR(**p)
    elif family=='kernel_ridge':estimator=KernelRidge(kernel='rbf',**p)
    elif family=='extra_trees':estimator=ExtraTreesRegressor(n_estimators=120,random_state=481,n_jobs=1,**p)
    elif family=='random_forest':estimator=RandomForestRegressor(n_estimators=120,random_state=481,n_jobs=1,**p)
    elif family=='boosting':estimator=HistGradientBoostingRegressor(max_iter=150,learning_rate=.05,min_samples_leaf=12,early_stopping=False,random_state=481,**p)
    else:estimator=HuberRegressor(max_iter=5000,tol=1e-5,**p)
    steps=[]
    if candidate['view']=='spline':steps.append(SplineTransformer(n_knots=3,degree=2,knots='quantile',extrapolation='linear',include_bias=False))
    steps+=[StandardScaler(),estimator]
    return make_pipeline(*steps)

def choose(rows,folds,responses):
    y=DATA[responses].to_numpy(float);results=[]
    for ci,candidate in enumerate(CANDIDATES):
        x=VIEWS[candidate['view']];errors=[]
        try:
            with warnings.catch_warnings():
                warnings.simplefilter('ignore')
                for fold in sorted(set(folds)):
                    tr=rows[folds!=fold];te=rows[folds==fold]
                    for j in range(len(responses)):
                        model=make_model(candidate).fit(x[tr],y[tr,j])
                        errors.append(np.abs(y[te,j]-model.predict(x[te])).mean()/y[tr,j].std(ddof=1))
            value=float(np.mean(errors))
        except Exception as error:
            value=float('inf')
            with (OUT/'failed_candidates.log').open('a',encoding='utf-8') as stream:stream.write(f'{candidate}: {error}\n')
        results.append(dict(candidate=ci,score=value,**candidate))
    frame=pd.DataFrame(results)
    selected={family:int(f.loc[f.score.idxmin(),'candidate']) for family,f in frame.groupby('family')}
    selected['flexible_selector']=int(frame.loc[frame.score.idxmin(),'candidate'])
    return selected,frame

def predict_candidate(ci,train,test,responses,family,fold):
    c=CANDIDATES[ci];x=VIEWS[c['view']];y=DATA[responses].to_numpy(float)
    records=[];models={}
    for j,response in enumerate(responses):
        with warnings.catch_warnings():
            warnings.simplefilter('ignore');model=make_model(c).fit(x[train],y[train,j])
        pred=model.predict(x[test]);fitted=model.predict(x[train]);models[response]=model
        training_r2=1-((y[train,j]-fitted)**2).sum()/((y[train,j]-y[train,j].mean())**2).sum()
        for k,row in enumerate(test):
            records.append(dict(family='nested_'+family,response=response,fold=int(fold),row_id=int(DATA.row_id.iloc[row]),
                observed=float(y[row,j]),prediction=float(pred[k]),training_sd=float(y[train,j].std(ddof=1)),
                training_adj_R2=np.nan,training_R2=float(training_r2),
                baseline_median=float(np.median(y[train,j])),n_parameters=np.nan,candidate=ci))
    return records,models

def run_pair(responses,label):
    rows=np.arange(len(DATA));outer=fold_vector('outer_folds.csv');records=[];selections=[]
    for fold in sorted(set(outer)):
        train=rows[outer!=fold];test=rows[outer==fold];inner=fold_vector('inner_folds.csv',train,outer=fold)
        selected,leaderboard=choose(train,inner,responses)
        leaderboard.drop(columns=['params']).to_csv(OUT/f'{label}_outer{fold}_inner_leaderboard.csv',index=False)
        for family,ci in selected.items():
            rr,_=predict_candidate(ci,train,test,responses,family,fold);records+=rr
            selections.append(dict(fold=int(fold),selection=family,candidate=ci,**CANDIDATES[ci]))
        pd.DataFrame(records).to_csv(OUT/f'{label}_outer_predictions.csv',index=False)
        print(label,'outer fold',fold,'completed; inner best',CANDIDATES[selected['flexible_selector']],flush=True)
    save_json(OUT/f'{label}_selections.json',selections)
    f,s=score_predictions(records);f.to_csv(OUT/f'{label}_outer_fold_scores.csv',index=False);s.to_csv(OUT/f'{label}_outer_summary.csv',index=False)
    print(label,'nested benchmark summaries:\n',s.to_string(index=False),flush=True)
    selected,leaderboard=choose(rows,fold_vector('original_folds.csv'),responses)
    leaderboard.to_csv(OUT/f'{label}_original_leaderboard.csv',index=False)
    ci=selected['flexible_selector'];rr,models=predict_candidate(ci,rows,rows,responses,'final',0)
    with (OUT/f'{label}_final_models.pkl').open('wb') as stream:pickle.dump(dict(candidate=CANDIDATES[ci],models=models),stream)
    save_json(OUT/f'{label}_final_candidate.json',CANDIDATES[ci])
    print(label,'done. Final exploratory candidate:',CANDIDATES[ci],flush=True)

if __name__=='__main__':
    import argparse
    p=argparse.ArgumentParser();p.add_argument('--pair',default='temperature',choices=['temperature','humidity']);args=p.parse_args()
    print('Benchmark configurations:',len(CANDIDATES),flush=True)
    run_pair(['Tdiff','Tdev'] if args.pair=='temperature' else ['RHdev','DPdev'],args.pair)
