% adapted from https://github.com/andrewjahn/SPM_Scripts/blob/master/convertOnsetTimes.m
function convert_events_bidsTospm(subID, taskID, stats_dir)

% clc;clear;

% subID = 'SC0';

% taskID = 'bimodalMotionAud';

% nordic = 1;


% nordic_tag = 'nordic';

% if ~nordic
    
%     nordic_tag = 'nonordic';
    
% end

% derivatives_dir = '/Volumes/PAUL/datalad/analysis_high-res_BLAM_NIH_vaso_sandbox/outputs/derivates_nodl';

% boco_dir = fullfile(derivatives_dir, [taskID '-vaso-preproc/sub-' subID '/boco_' nordic_tag]);

% stats_dir = fullfile(derivatives_dir, [taskID '-vaso-preproc/sub-' subID '/stats_spm_average-runs-' nordic_tag]);

% if ~exist(output_dir, 'dir')
%     mkdir(output_dir)
% end

subID = num2str(subID, '%02d'); % Zero-pads each number so that the subID ID is 2 characters long

% list all the log files in stats_dir
log_files = dir(fullfile(stats_dir, ['sub-' subID '_ses-*_task-' taskID '_run-*_events.tsv']));

for iRun = 1:length(log_files)
    
    filename = fullfile(stats_dir, log_files(iRun).name);

    fprintf('Processing file: %s\n', filename);

    % Get session and run number from filename
    % Extract session and run number from filename
    tokens = regexp(log_files(iRun).name, 'sub-\w+_ses-(\d+)_task-\w+_run-(\d+)_events.tsv', 'tokens');
    session_number = str2double(tokens{1}{1});
    run_number = str2double(tokens{1}{2});

    fprintf('Session number: %d, Run number: %d\n', session_number, run_number);

    % Read onset times file
    Run_onsetTimes = tdfread(filename, '\t'); % Read onset times file
    Run_onsetTimes.trial_type = string(Run_onsetTimes.trial_type); % Convert char array to string array, to make logical comparisons easier

    Run_Static = [];
    Run_Motion_Horizontal = [];
    Run_Motion_Vertical = [];
    Run_Response = [];

    static = 'visual_static';
    motion_horizontal = 'visual_motion_horizontal';
    motion_vertical = 'visual_motion_vertical';
    response = 'response';

    if strcmp(taskID, 'bimodalMotionAud')

        static = 'auditory_static';
        motion_horizontal = 'auditory_motion_horizontal';
        motion_vertical = 'auditory_motion_vertical'; 

    end

    for i = 1:length(Run_onsetTimes.onset)

        if strtrim(Run_onsetTimes.trial_type(i,:)) == static

            Run_Static = [Run_Static; Run_onsetTimes.onset(i,:) Run_onsetTimes.duration(i,:)];

            fprintf('trial: %s - onset: %i \n\n', static, Run_onsetTimes.onset(i,:))
    
        elseif strtrim(Run_onsetTimes.trial_type(i,:)) == motion_horizontal

            Run_Motion_Horizontal = [Run_Motion_Horizontal; Run_onsetTimes.onset(i,:) Run_onsetTimes.duration(i,:)];

            fprintf('trial: %s - onset: %i\n\n', motion_horizontal, Run_onsetTimes.onset(i,:))
            
        elseif strtrim(Run_onsetTimes.trial_type(i,:)) == motion_vertical
        
            Run_Motion_Vertical = [Run_Motion_Vertical; Run_onsetTimes.onset(i,:) Run_onsetTimes.duration(i,:)];
        
            fprintf('trial: %s - onset: %i\n\n', motion_vertical, Run_onsetTimes.onset(i,:))
            
        elseif strtrim(Run_onsetTimes.trial_type(i,:)) == response
        
            Run_Response = [Run_Response; Run_onsetTimes.onset(i,:) Run_onsetTimes.duration(i,:)];
        
            fprintf('trial: %s - onset: %i\n\n', response, Run_onsetTimes.onset(i,:))
            
        end

    end
   
    % Save timing files into text files

    fid = fopen(fullfile(stats_dir, ...
                         ['sub-' subID ...
                         '_ses-' num2str(session_number, '%02d') ...
                         '_task-' taskID ...
                         '_run-' num2str(run_number, '%02d') ...
                         '_desc-' regexprep(static, '_([a-z])', '${upper($1)}') ...
                         '_events.txt']),'w');
    fprintf(fid,'%.2f %.2f\n', Run_Static');
    fclose(fid);

    fid = fopen(fullfile(stats_dir, ...
                         ['sub-' subID ...
                         '_ses-' num2str(session_number, '%02d') ...
                         '_task-' taskID ...
                         '_run-' num2str(run_number, '%02d') ...
                         '_desc-' regexprep(motion_horizontal, '_([a-z])', '${upper($1)}') ...
                         '_events.txt']),'w');
    fprintf(fid,'%.2f %.2f\n', Run_Motion_Horizontal');
    fclose(fid);

    fid = fopen(fullfile(stats_dir,  ...
                        ['sub-' subID ...
                        '_ses-' num2str(session_number, '%02d') ...
                        '_task-' taskID ...
                        '_run-' num2str(run_number, '%02d') ...
                        '_desc-' regexprep(motion_vertical, '_([a-z])', '${upper($1)}') ...
                        '_events.txt']),'w');
    fprintf(fid,'%.2f %.2f\n', Run_Motion_Vertical');
    fclose(fid);

    fid = fopen(fullfile(stats_dir,  ...
                        ['sub-' subID ...
                        '_ses-' num2str(session_number, '%02d') ...
                        '_task-' taskID ...
                        '_run-' num2str(run_number, '%02d') ...
                        '_desc-' regexprep(response, '_([a-z])', '${upper($1)}') ...
                        '_events.txt']),'w');
    fprintf(fid,'%.2f %.2f\n', Run_Response');
    fclose(fid);

end