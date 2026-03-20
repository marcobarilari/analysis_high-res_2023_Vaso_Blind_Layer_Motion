function stats_firstLv_average_runs(subID, taskID, contrast, nordic, TR, derivatives_dir)

% clc;clear;

% subID = 'SC08';

% taskID = 'bimodalMotionAud';

% contrast = 'BOLD';

% nordic = 1;

% TR = 3.83;

nordic_tag = 'nordic';

if ~nordic
    
    nordic_tag = 'nonordic';
    
end


preproc_dir = fullfile(derivatives_dir, ...
                    ['lfmri-preproc_task-' taskID], ...
                    ['sub-' subID], ...
                    'func');

                
stats_dir = fullfile(derivatives_dir, ...
                     ['lfmri-stats_task-' taskID], ...
                     ['sub-' subID]);

spm_output_dir = fullfile(stats_dir, ...
                      ['task-' taskID, ...
                      '_space-individual' ...
                      '_desc-averagedRun' ...
                      '_acq-' contrast ...
                      '_FWHM-' '0'] );

% task-auditoryLocalizer_space-individual_FWHM-0


if ~exist(spm_output_dir, 'dir')
    mkdir(spm_output_dir)
end

% Define the pattern to search for
pattern = ['*' taskID '*' 'average' '*' 'preproc_' contrast '.nii.gz'];

% Get the list of files matching the pattern
preproc_files = dir(fullfile(preproc_dir, pattern));

% Display the matching files
fprintf(' Will run the GLM on these files: ');
for i = 1:length(preproc_files)
    disp(files(i).name);
end

for i = 1:length(preproc_files)

    preproc_img = fullfile(preproc_dir, preproc_files(i).name);
        
    copyfile(preproc_img, spm_output_dir);

    gunzip(fullfile(spm_output_dir, '*.gz'));
    delete(fullfile(spm_output_dir, '*.gz'));

end

% Define the pattern to search for
pattern = ['*' taskID '*' 'average' '*' 'preproc_' contrast '.nii'];

% Get the list of files matching the pattern
preproc_files = dir(fullfile(spm_output_dir, pattern));

% Prepare the conditions to test
static = 'visual_static';
motion_horizontal = 'visual_motion_horizontal';
motion_vertical = 'visual_motion_vertical';

if strcmp(taskID, 'bimodalMotionAud')
    
    static = 'auditory_static';
    motion_horizontal = 'auditory_motion_horizontal';
    motion_vertical = 'auditory_motion_vertical';
    
end

static_events = load(fullfile(stats_dir, [static '.txt']));
                          
motion_events = load(fullfile(stats_dir, [motion '.txt']));
                          
% response_events = load(fullfile(['/Volumes/PAUL/datalad/analysis_high-res_BLAM_NIH_vaso_sandbox/outputs/derivates_nodl/bimodalMotionVis-vaso-preproc/sub-' subID '/stats_spm_'  nordic_tag '/'], ...
%                               'visual_response.txt'));

matlabbatch = [];

spmMatFile = { fullfile(spm_output_dir, 'SPM.mat') };

%% fMRI model specification
matlabbatch{1}.spm.stats.fmri_spec.dir = {spm_output_dir};
matlabbatch{1}.spm.stats.fmri_spec.timing.units = 'secs';
matlabbatch{1}.spm.stats.fmri_spec.timing.RT = TR;
matlabbatch{1}.spm.stats.fmri_spec.timing.fmri_t = 16;
matlabbatch{1}.spm.stats.fmri_spec.timing.fmri_t0 = 8;
matlabbatch{1}.spm.stats.fmri_spec.sess.scans = {preproc_img};
matlabbatch{1}.spm.stats.fmri_spec.sess.cond(1).name = 'static';
matlabbatch{1}.spm.stats.fmri_spec.sess.cond(1).onset = static_events(:, 1);
matlabbatch{1}.spm.stats.fmri_spec.sess.cond(1).duration = static_events(:, 2);
matlabbatch{1}.spm.stats.fmri_spec.sess.cond(1).tmod = 0;
matlabbatch{1}.spm.stats.fmri_spec.sess.cond(1).pmod = struct('name', {}, 'param', {}, 'poly', {});
matlabbatch{1}.spm.stats.fmri_spec.sess.cond(1).orth = 1;
matlabbatch{1}.spm.stats.fmri_spec.sess.cond(2).name = 'motion';
matlabbatch{1}.spm.stats.fmri_spec.sess.cond(2).onset = motion_events(:, 1);
matlabbatch{1}.spm.stats.fmri_spec.sess.cond(2).duration = motion_events(:, 2);
matlabbatch{1}.spm.stats.fmri_spec.sess.cond(2).tmod = 0;
matlabbatch{1}.spm.stats.fmri_spec.sess.cond(2).pmod = struct('name', {}, 'param', {}, 'poly', {});
matlabbatch{1}.spm.stats.fmri_spec.sess.cond(2).orth = 1;
% matlabbatch{1}.spm.stats.fmri_spec.sess.cond(3).name = 'response';
% matlabbatch{1}.spm.stats.fmri_spec.sess.cond(3).onset = response_events(:, 1);
% matlabbatch{1}.spm.stats.fmri_spec.sess.cond(3).duration = 0;
% matlabbatch{1}.spm.stats.fmri_spec.sess.cond(3).tmod = 0;
% matlabbatch{1}.spm.stats.fmri_spec.sess.cond(3).pmod = struct('name', {}, 'param', {}, 'poly', {});
% matlabbatch{1}.spm.stats.fmri_spec.sess.cond(3).orth = 1;
matlabbatch{1}.spm.stats.fmri_spec.sess.multi = {''};
matlabbatch{1}.spm.stats.fmri_spec.sess.regress = struct('name', {}, 'val', {});
matlabbatch{1}.spm.stats.fmri_spec.sess.multi_reg = {''};
matlabbatch{1}.spm.stats.fmri_spec.sess.hpf = 128;
matlabbatch{1}.spm.stats.fmri_spec.fact = struct('name', {}, 'levels', {});
matlabbatch{1}.spm.stats.fmri_spec.bases.hrf.derivs = [1 0];
matlabbatch{1}.spm.stats.fmri_spec.volt = 1;
matlabbatch{1}.spm.stats.fmri_spec.global = 'None';
matlabbatch{1}.spm.stats.fmri_spec.mthresh = -Inf;
matlabbatch{1}.spm.stats.fmri_spec.mask = {''};
matlabbatch{1}.spm.stats.fmri_spec.cvi = 'FAST';
%% Model estimation
matlabbatch{2}.spm.stats.fmri_est.spmmat(1) = spmMatFile;
matlabbatch{2}.spm.stats.fmri_est.write_residuals = 0;
matlabbatch{2}.spm.stats.fmri_est.method.Classical = 1;
%% Contast
matlabbatch{3}.spm.stats.con.spmmat(1) = spmMatFile;
matlabbatch{3}.spm.stats.con.consess{1}.tcon.name = 'static';
matlabbatch{3}.spm.stats.con.consess{1}.tcon.weights = 1;
matlabbatch{3}.spm.stats.con.consess{1}.tcon.sessrep = 'replsc';
matlabbatch{3}.spm.stats.con.consess{2}.tcon.name = 'motion';
matlabbatch{3}.spm.stats.con.consess{2}.tcon.weights = [0 0 1];
matlabbatch{3}.spm.stats.con.consess{2}.tcon.sessrep = 'replsc';
matlabbatch{3}.spm.stats.con.consess{3}.tcon.name = 'static_gt_motion';
matlabbatch{3}.spm.stats.con.consess{3}.tcon.weights = [1 0 -1];
matlabbatch{3}.spm.stats.con.consess{3}.tcon.sessrep = 'replsc';
matlabbatch{3}.spm.stats.con.consess{4}.tcon.name = 'motion_gt_static';
matlabbatch{3}.spm.stats.con.consess{4}.tcon.weights = [-1 0 1];
matlabbatch{3}.spm.stats.con.consess{4}.tcon.sessrep = 'replsc';
matlabbatch{3}.spm.stats.con.delete = 0;

%% Run it

save(fullfile(spm_output_dir, 'matlabbatch.mat'), 'matlabbatch')
spm_jobman('run', matlabbatch);


