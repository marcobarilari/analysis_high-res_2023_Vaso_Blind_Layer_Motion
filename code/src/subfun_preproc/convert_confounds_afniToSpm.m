function convert_confounds_afniToSpm(subID, taskID, derivatives_dir)

    preproc_sub_dir = fullfile(derivatives_dir, ...
                    ['lfmri-preproc_task-' taskID], ...
                    ['sub-' subID], ...
                    'ses-02', ...
                    'func');

    % List confounds files
    pattern = ['*desc-confounds_timeseries.param.1D'];   

    confounds_files = dir(fullfile(preproc_sub_dir, pattern)); 

    if size(confounds_files, 1) == 0

        error('--- NO MOTION PARAMETERS FOUND !!!!!')

    end

    % Define headers
    headers = {'Trans_x', 'Trans_y', 'Trans_z', 'Rot_x', 'Rot_y', 'Rot_z'};

    % Loop through the confounds files
    for i = 1:numel(confounds_files)

        % Get the confounds file name
        confounds_file = fullfile(confounds_files(i).folder, confounds_files(i).name);

        % Read the motion parameters, skipping non-numeric lines
        fid = fopen(confounds_file, 'r');
        data = textscan(fid, '%f %f %f %f %f %f', 'HeaderLines', 1, 'CommentStyle', '#');
        fclose(fid);

        % Convert the cell array to a matrix
        motion_params = cell2mat(data);

        new_name = strrep(confounds_files(i).name, '.param.1D', '.tsv');

        % Define the output TSV file path
        output_tsv = fullfile(confounds_files(i).folder, new_name);

        % Write the headers and motion parameters to a TSV file
        fid = fopen(output_tsv, 'w');
        fprintf(fid, '%s\t%s\t%s\t%s\t%s\t%s\n', headers{:});
        fclose(fid);

        % Append the motion parameters with full precision
        fid = fopen(output_tsv, 'a');
        fprintf(fid, '%.6f\t%.6f\t%.6f\t%.6f\t%.6f\t%.6f\n', motion_params');
        fclose(fid);

        % Display a message indicating the file has been saved
        fprintf('Motion parameters saved to %s\n', output_tsv);
    end
end