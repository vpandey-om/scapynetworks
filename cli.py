import argparse
import os
from scanpy_pipeline import run_scanpy_analysis
from run_grn_analysis import run_grn_analysis 

def main():
    # 1. Set up the terminal commands
    parser = argparse.ArgumentParser(description="Survom: 1-Click Single-Cell & GRN Pipeline")
    parser.add_argument("data_folder", help="Path to the folder containing your 10x matrix files")
    
    # --- SCANPY PARAMETERS ---
    parser.add_argument("--min-genes", type=int, default=200, help="Minimum genes per cell (default: 200)")
    parser.add_argument("--min-cells", type=int, default=3, help="Minimum cells per gene (default: 3)")
    parser.add_argument("--n-pcs", type=int, default=30, help="Number of principal components for PCA (default: 30)")
    parser.add_argument("--norm", type=str, default="median", help="Normalization method (default: median)")
    parser.add_argument("--n-vars", type=int, default=2000, help="Number of highly variable genes (default: 2000)")
    parser.add_argument("--resolution", type=float, default=0.8, help="Clustering resolution (default: 0.8)")
    
    # NEW: Clustering method choice (forces the user to pick either louvain or leiden)
    parser.add_argument("--cluster-method", type=str, choices=["louvain", "leiden"], default="louvain", help="Clustering algorithm (default: louvain)")
    
    # --- GRN COMMANDS ---
    parser.add_argument("--run-grn", action="store_true", help="Include this flag to run CellOracle GRN inference after Scanpy")
    parser.add_argument("--species", type=str, default="mouse", help="Species for GRN base network (e.g., mouse, human)")
    parser.add_argument("--alpha", type=float, default=10.0, help="Alpha value for GRN sparsity (default: 10.0)")
    
    args = parser.parse_args()

    # 2. Check if the folder exists
    if not os.path.exists(args.data_folder):
        print(f"❌ Error: Could not find folder '{args.data_folder}'")
        return

    print(f"🚀 Starting Survom Analysis on: {args.data_folder}")
    print("⏳ Processing single-cell data... This may take a few minutes.")
    
    # 3. Run your Scanpy backend code
    try:
        # Pushing the dynamic arguments into the pipeline
        result_dir, _, _, adata_path = run_scanpy_analysis(
            dataset_path=args.data_folder,
            min_genes_per_cell=args.min_genes,
            min_cells_per_gene=args.min_cells,
            norm_method=args.norm,
            n_variable_genes=args.n_vars,
            feature_selection_method="vst",
            n_pcs=args.n_pcs,
            umap_min_dist=0.3,
            umap_n_neighbors=30,
            clustering_resolution=args.resolution,
            clustering_method=args.cluster_method, # <-- Changed to dynamic!
            ranking_method="wilcoxon",
            tool_choice="scanpy",
            debug=False,
            mt_filter_enabled=True,
            mt_lower=0.0,
            mt_upper=20.0,
            mt_prefix="MT-"
        )
        print(f"✅ Single-Cell Analysis Complete! Results saved in: {result_dir}")
        
        # 4. Run GRN if the user asked for it
        if args.run_grn:
            print(f"\n🧬 --run-grn flag detected! Starting CellOracle GRN Inference for {args.species}...")
            grn_output_dir = os.path.join(result_dir, "grn_output")
            
            run_grn_analysis(
                h5ad_path=adata_path, 
                species=args.species,
                clustering_method=args.cluster_method, # <-- Changed so CellOracle looks for the correct column!
                alpha=args.alpha,
                output_dir=grn_output_dir
            )
            print(f"✅ GRN Analysis Complete! Network files saved in: {grn_output_dir}")

    except Exception as e:
        print(f"❌ Pipeline failed: {e}")

if __name__ == "__main__":
    main()