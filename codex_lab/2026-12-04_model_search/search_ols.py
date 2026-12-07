"""Reproducible grouped transformation/subset/interaction OLS search."""
from common import *
from datetime import datetime
OUT=ROOT/'ols_search'; OUT.mkdir(exist_ok=True)
FEATURES={}
MENUS=[]

def add_group(var, options):
    x=DATA[var].to_numpy(float)
    menu=[[]]
    for labels, functions in options:
        names=[]
        for label,fun in zip(labels,functions):
            FEATURES[label]=fun(x)
            names.append(label)
        menu.append(names)
    MENUS.append(menu)

identity=lambda x:x
add_group('NDVI', [(['NDVI'],[identity]),(['NDVI2'],[lambda x:x*x]),
 (['sqrt_NDVI'],[np.sqrt]),(['log_NDVI'],[np.log]),
 (['NDVI','NDVI2'],[identity,lambda x:x*x]),
 (['NDVI','NDVI2','NDVI3'],[identity,lambda x:x*x,lambda x:x**3])])
add_group('albedo',[(['albedo'],[identity]),(['sqrt_albedo'],[np.sqrt]),
 (['log_albedo'],[np.log]),(['inverse_albedo'],[lambda x:1/x]),
 (['albedo','albedo2'],[identity,lambda x:x*x])])
add_group('Bareafrac',[(['Bareafrac'],[identity]),(['sqrt_Bareafrac'],[np.sqrt]),
 (['Bareafrac2'],[lambda x:x*x]),(['log1p_Bareafrac'],[np.log1p]),
 (['Bareafrac','Bareafrac2'],[identity,lambda x:x*x])])
add_group('Bheight',[(['Bheight'],[identity]),(['sqrt_Bheight'],[np.sqrt]),
 (['log1p_Bheight'],[np.log1p]),(['asinh_Bheight'],[np.arcsinh]),
 (['Bheight','Bheight2'],[identity,lambda x:x*x])])
add_group('elevation',[(['elevation'],[identity]),(['sqrt_elevation'],[np.sqrt]),
 (['log1p_elevation'],[np.log1p]),(['asinh_elevation'],[np.arcsinh]),
 (['elevation','elevation2'],[identity,lambda x:x*x])])
add_group('waterfrac',[(['waterfrac'],[identity]),(['sqrt_waterfrac'],[np.sqrt]),
 (['waterfrac2'],[lambda x:x*x]),(['asinh10_waterfrac'],[lambda x:np.arcsinh(10*x)]),
 (['water_present'],[lambda x:(x>0).astype(float)]),
 (['sqrt_waterfrac','waterfrac'],[np.sqrt,identity]),
 (['water_present','sqrt_waterfrac'],[lambda x:(x>0).astype(float),np.sqrt])])

# Interaction main-effect hierarchy is checked by required FEATURE labels.
INTERACTIONS=[('NDVI','albedo'),('NDVI','sqrt_waterfrac'),('NDVI2','sqrt_waterfrac'),
 ('NDVI','Bareafrac'),('albedo','Bareafrac'),('albedo','sqrt_waterfrac'),
 ('Bareafrac','sqrt_waterfrac'),('Bheight','elevation'),
 ('log1p_Bheight','elevation'),('sqrt_Bheight','elevation'),
 ('NDVI','elevation'),('Bareafrac','elevation')]
for a,b in INTERACTIONS: FEATURES[a+'__X__'+b]=FEATURES[a]*FEATURES[b]
NAMES=list(FEATURES)
INDEX={v:i for i,v in enumerate(NAMES)}
X=np.column_stack([FEATURES[v] for v in NAMES])
assert np.isfinite(X).all()

def state_features(state):
    selected=[v for i,s in enumerate(state[:6]) for v in MENUS[i][s]]
    for k,(a,b) in enumerate(INTERACTIONS):
        if state[6]&(1<<k):
            if a not in selected or b not in selected: return None
            selected.append(a+'__X__'+b)
    return selected if len(selected)<=11 else None

class Scorer:
    def __init__(self,rows,folds,responses):
        self.rows=np.asarray(rows);self.responses=responses;self.cache={}
        y=DATA[responses].to_numpy(float)
        self.parts=[]
        for fold in sorted(set(folds)):
            tr=self.rows[folds!=fold];te=self.rows[folds==fold]
            mu=X[tr].mean(0);sd=X[tr].std(0);sd[sd<1e-14]=1
            A=np.column_stack([np.ones(len(tr)),(X[tr]-mu)/sd])
            B=np.column_stack([np.ones(len(te)),(X[te]-mu)/sd])
            self.parts.append((A.T@A,A.T@y[tr],B,y[te],y[tr].std(0,ddof=1)))
    def __call__(self,state):
        if state in self.cache:return self.cache[state]
        labels=state_features(state)
        if labels is None:return (float('inf'),float('inf'))
        cols=[0]+[INDEX[v]+1 for v in labels]
        errors=[]
        for G,H,B,y,ysd in self.parts:
            g=G[np.ix_(cols,cols)]
            try:
                if np.linalg.eigvalsh(g)[0]<1e-8: raise np.linalg.LinAlgError()
                beta=np.linalg.solve(g,H[cols])
                errors.append((np.abs(y-B[:,cols]@beta).mean(0)/ysd).mean())
            except np.linalg.LinAlgError:
                self.cache[state]=(float('inf'),float('inf'));return self.cache[state]
        raw=float(np.mean(errors)); result=(raw+.00075*len(labels),raw)
        self.cache[state]=result
        return result

def clean_interactions(state):
    base=[v for i,s in enumerate(state[:6]) for v in MENUS[i][s]]
    bits=state[6]
    for k,(a,b) in enumerate(INTERACTIONS):
        if a not in base or b not in base:bits &= ~(1<<k)
    return tuple(state[:6])+(bits,)

def coordinate(scorer,start,sweeps=4):
    state=start
    for _ in range(sweeps):
        old=state
        for g in range(6):
            proposals=[]
            for v in range(len(MENUS[g])):
                p=list(state);p[g]=v;proposals.append(clean_interactions(tuple(p)))
            winner=min(proposals+[state],key=lambda s:scorer(s)[0])
            if scorer(winner)[0]<scorer(state)[0]-1e-6:state=winner
        if state==old:break
    return state

def search(rows,folds,responses):
    scorer=Scorer(rows,folds,responses)
    starts=[(1,1,1,1,1,1,0),(5,1,1,1,1,2,0),
            (5,1,1,0,1,2,0),(0,0,0,0,0,0,0),
            (2,1,1,1,1,1,0),(6,1,1,3,1,2,0)]
    rng=np.random.default_rng(7429)
    for _ in range(10):starts.append(tuple(int(rng.integers(len(m))) for m in MENUS)+(0,))
    winners=[coordinate(scorer,s) for s in starts]
    # Small beam expansion prevents committing to one coordinate-descent basin.
    for _ in range(2):
        beam=sorted(set(winners),key=lambda s:scorer(s)[0])[:5]
        for s in beam:
            for g in range(6):
                for v in range(len(MENUS[g])):
                    p=list(s);p[g]=v
                    winners.append(coordinate(scorer,tuple(p),sweeps=2))
    # Allow up to two explicitly hierarchical interactions.
    for s in sorted(set(winners),key=lambda s:scorer(s)[0])[:6]:
        current=s
        for _ in range(2):
            props=[current]
            for k in range(len(INTERACTIONS)):
                p=current[:6]+(current[6]|(1<<k),)
                if state_features(p) is not None:props.append(p)
            winner=min(props,key=lambda t:scorer(t)[0])
            if scorer(winner)[0]>=scorer(current)[0]-1e-6:break
            current=coordinate(scorer,winner,sweeps=2)
        winners.append(current)
    finite=[s for s in scorer.cache if np.isfinite(scorer.cache[s][0])]
    best=min(finite,key=lambda s:scorer(s)[0])
    return best,scorer

def fit_state(state,train,test,responses):
    labels=state_features(state);cols=[INDEX[v] for v in labels]
    A=X[train][:,cols];B=X[test][:,cols]
    mu=A.mean(0);sd=A.std(0);sd[sd<1e-14]=1
    A=np.column_stack([np.ones(len(train)),(A-mu)/sd]);B=np.column_stack([np.ones(len(test)),(B-mu)/sd])
    y=DATA[responses].to_numpy(float)
    beta,_,rank,_=np.linalg.lstsq(A,y[train],rcond=None)
    pred=B@beta;fitted=A@beta
    r2=1-((y[train]-fitted)**2).sum(0)/((y[train]-y[train].mean(0))**2).sum(0)
    adjusted=1-(1-r2)*(len(train)-1)/(len(train)-rank)
    records=[]
    for j,response in enumerate(responses):
        for k,row in enumerate(test):
            records.append(dict(row_id=int(DATA.row_id.iloc[row]),response=response,
                prediction=float(pred[k,j]),observed=float(y[row,j]),training_sd=float(y[train,j].std(ddof=1)),
                training_adj_R2=float(adjusted[j]),baseline_median=float(np.median(y[train,j])),n_parameters=int(rank)))
    raw=beta[1:]/sd[:,None]
    intercept=beta[0]-(mu[:,None]*raw).sum(0)
    return records,dict(features=labels,coefficients={r:{'Intercept':float(intercept[j]),**{v:float(raw[k,j]) for k,v in enumerate(labels)}} for j,r in enumerate(responses)})

def run_pair(responses,label):
    rows=np.arange(len(DATA)); outer=fold_vector('outer_folds.csv')
    records=[];selected=[]
    for fold in sorted(set(outer)):
        train=rows[outer!=fold];test=rows[outer==fold]
        inner=fold_vector('inner_folds.csv',train,outer=fold)
        best,scorer=search(train,inner,responses)
        rec,model=fit_state(best,train,test,responses)
        for r in rec:r.update(fold=int(fold),family='nested_OLS_search')
        records+=rec
        selected.append(dict(outer_fold=int(fold),state=best,inner_rMAE=scorer(best)[1],evaluated=len(scorer.cache),**model))
        print(label,'outer selection',fold,'complete:',len(scorer.cache),'candidates;',model['features'],flush=True)
        save_json(OUT/f'{label}_selected_outer.json',selected)
    pd.DataFrame(records).to_csv(OUT/f'{label}_outer_predictions.csv',index=False)
    f,s=score_predictions(records);f.to_csv(OUT/f'{label}_outer_fold_scores.csv',index=False);s.to_csv(OUT/f'{label}_outer_summary.csv',index=False)
    # Original-fold final choice: exploratory performance only.
    original=fold_vector('original_folds.csv');best,scorer=search(rows,original,responses)
    rec,model=fit_state(best,rows,rows,responses)
    model.update(state=best,responses=responses,original_selection_rMAE=scorer(best)[1],evaluated=len(scorer.cache))
    save_json(OUT/f'{label}_final_model.json',model)
    leaders=[]
    for state,(objective,error) in sorted(scorer.cache.items(),key=lambda kv:kv[1][0])[:100]:
        leaders.append(dict(rMAE_pair=error,penalized_objective=objective,n_terms=len(state_features(state)),features=' + '.join(state_features(state))))
    pd.DataFrame(leaders).to_csv(OUT/f'{label}_leaderboard_top100.csv',index=False)
    for name,state in [('final_selected',best),('original_six',(1,1,1,1,1,1,0)),('user_snapshot',(5,1,1,0,1,2,0)),('earlier_candidate',(5,1,1,1,1,2,0))]:
        rr=[]
        for fold in sorted(set(original)):
            train=rows[original!=fold];test=rows[original==fold]
            rec,_=fit_state(state,train,test,responses)
            for r in rec:r.update(fold=int(fold),family=name)
            rr+=rec
        ff,ss=score_predictions(rr)
        ss.to_csv(OUT/f'{label}_{name}_original_summary.csv',index=False)
        pd.DataFrame(rr).to_csv(OUT/f'{label}_{name}_original_predictions.csv',index=False)
    print('\n',label,'NESTED RESULTS\n',s.to_string(index=False),flush=True)
    print('Final exploratory specification:',model['features'],flush=True)

if __name__=='__main__':
    import argparse
    parser=argparse.ArgumentParser();parser.add_argument('--pair',default='temperature',choices=['temperature','humidity'])
    args=parser.parse_args()
    run_pair(['Tdiff','Tdev'] if args.pair=='temperature' else ['RHdev','DPdev'],args.pair)
