{ Copyright (C) 2026 by Bill Stewart (bstewart at iname.com)

  This program is free software: you can redistribute it and/or modify it under
  the terms of the GNU General Public License as published by the Free Software
  Foundation, either version 3 of the License, or (at your option) any later
  version.

  This program is distributed in the hope that it will be useful, but WITHOUT
  ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
  FOR A PARTICULAR PURPOSE. See the GNU General Public License for more
  details.

  You should have received a copy of the GNU General Public License
  along with this program. If not, see https://www.gnu.org/licenses/.

}

program run;

{$MODE OBJFPC}
{$MODESWITCH UNICODESTRINGS}
{$R *.res}

// wargcv and wgetopts - https://github.com/Bill-Stewart/wargcv/
// WindowsMessages - https://github.com/Bill-Stewart/WindowsMessages
// WindowsString - https://github.com/Bill-Stewart/WindowsString
uses
  wargcv,
  wgetopts,
  WindowsMessages,
  WindowsString,
  Utility,
  windows;

const
  APP_TITLE = 'run';
  APP_COPYRIGHT = '(C) 2026 by Bill Stewart (bstewart AT iname.com)';

type
  TCommandLine = object
    ErrorCode: Word;
    ErrorMessage: string;
    Elevate: Boolean;
    Help: Boolean;
    Quiet: Boolean;
    ProgramInExeDir: Boolean;
    Wait: Boolean;
    WindowStyle: TWindowStyle;
    WorkingDirectory: string;
    ProgramFileName: string;
    ProgramParameters: string;
    procedure Parse();
  end;

procedure Usage();
var
  Msg: string;
begin
  Msg := APP_TITLE + ' ' + GetFileVersion(ParamStr(0)) + ' - ' + APP_COPYRIGHT + #10
    + #10
    + 'This is free software and comes with ABSOLUTELY NO WARRANTY.' + #10
    + #10
    + 'Runs a program.' + #10
    + #10
    + 'Usage: ' + APP_TITLE + ' [parameters] program [-- ...]]' + #10
    + #10
    + 'Parameters:' + #10
    + #10
    + '--workingdir="path" - Specify a working directory' + #10
    + '--elevate - Request elevation (run as administrator)' + #10 
    + '--programinexedir - Program is in same directory as executable' + #10
    + '--quiet - Suppress error messages' + #10
    + '--wait - Wait for exit and return process exit code' + #10
    + '--windowstyle=style - Specify a window style' + #10
    + #10
    + 'program - Filename of program to run' + #10
    + 'everything after -- is parameters for the program' + #10
    + #10
    + '--windowstyle style must be one of the following: Normal, Minimized, '
    + 'Maximized, Hidden, NormalNotActive, or MinimizedNotActive' + #10
    + #10
    + 'Parameter names are case-sensitive.';
  MessageBoxW(0,  // HWND    hWnd
    PChar(Msg),   // LPCWSTR lpText
    APP_TITLE,    // LPCWSTR lpCaption
    0);           // UINT    uType
end;

procedure TCommandLine.Parse();
var
  Opts: array[1..8] of TOption;
  Opt: Char;
  I: Integer;
  Found: Boolean;
  FoundFileName: string;
begin
  // Set up array of options; requires final option with empty name;
  // set Value member to specify short option match for GetLongOps
  with Opts[1] do
  begin
    Name := 'workingdirectory';
    Has_arg := Required_Argument;
    Flag := nil;
    Value := 'd';
  end;
  with Opts[2] do
  begin
    Name := 'elevate';
    Has_arg := No_Argument;
    Flag := nil;
    Value := 'e';
  end;
  with Opts[3] do
  begin
    Name := 'help';
    Has_arg := No_Argument;
    Flag := nil;
    Value := 'h';
  end;
  with Opts[4] do
  begin
    Name := 'programinexedir';
    Has_arg := No_Argument;
    Flag := nil;
    Value := #0;
  end;
  with Opts[5] do
  begin
    Name := 'quiet';
    Has_arg := No_Argument;
    Flag := nil;
    Value := 'q';
  end;
  with Opts[6] do
  begin
    Name := 'wait';
    Has_arg := No_Argument;
    Flag := nil;
    Value := 'w';
  end;
  with Opts[7] do
  begin
    Name := 'windowstyle';
    Has_arg := No_Argument;
    Flag := nil;
    Value := 'W';
  end;
  with Opts[8] do
  begin
    Name := '';
    Has_arg := No_Argument;
    Flag := nil;
    Value := #0;
  end;
  // Initialize defaults
  ErrorCode := 0;
  ErrorMessage := '';
  Elevate := false;
  Help := false;
  Quiet := false;
  ProgramInExeDir := false;
  Wait := false;
  WindowStyle := Normal;
  WorkingDirectory := '';
  ProgramFileName := '';
  ProgramParameters := '';
  {$IFNDEF DEBUG}
  OptErr := false;  // no error output from wgetopts
  {$ENDIF}
  repeat
    Opt := GetLongOpts('d:ehqwW::', @Opts[1], I);
    case Opt of
      'd':
      begin
        if OptArg = '' then
        begin
          ErrorCode := ERROR_INVALID_PARAMETER;
          ErrorMessage := '--workingdirectory parameter requires an argument';
        end
        else
        begin
          WorkingDirectory := OptArg;
          if not DirExists(WorkingDirectory) then
          begin
            ErrorCode := ERROR_PATH_NOT_FOUND;
            ErrorMessage := 'Path not found - ''' + WorkingDirectory + '''';
          end;
        end;
      end;
      'e': Elevate := true;
      'h': Help := true;
      'q': Quiet := true;
      'w': Wait := true;
      'W':
      begin
        case LowercaseString(OptArg) of
          'hidden': WindowStyle := Hidden;
          'normal': WindowStyle := Normal;
          'minimized': WindowStyle := Minimized;
          'maximized': WindowStyle := Maximized;
          'normalnotactive': WindowStyle := NormalNotActive;
          'minimizednotactive': WindowStyle := MinimizedNotActive;
          else
          begin
            ErrorCode := ERROR_INVALID_PARAMETER;
            ErrorMessage := '--windowstyle argument must be one of the following: ' +
              '''Hidden'', ''Normal'', ''Minimized'', ''Maximized'', ''NormalNotActive'', or ''MinimizedNotActive''';
          end;
        end;
      end;
      #0:
      begin
        case LowercaseString(Opts[I].Name) of
          'programinexedir': ProgramInExeDir := true;
        end;
      end;
      '?':
      begin
        ErrorCode := ERROR_INVALID_PARAMETER;
        ErrorMessage := 'Invalid parameter specified; use --help (-h) for usage information';
      end;
    end; //case Opt
  until Opt = EndOfOptions;
  ProgramFileName := ParamStr(OptInd);
  if ProgramInExeDir then
    ProgramFileName := AppendStr(GetParentPath(ParamStr(0)), ProgramFileName, '\');
  Found := false;
  if (Pos('\', ProgramFileName) > 0) or (Pos('/', ProgramFileName) > 0) then
    Found := FileExists(ProgramFileName)
  else
  begin
    Found := FileExists(ProgramFileName);
    if not Found then
    begin
      Found := FindFileInPath('', ProgramFileName, FoundFileName) = ERROR_SUCCESS;
      if Found then
        ProgramFileName := FoundFileName;
    end;
  end;
  if not Found then
  begin
    ErrorCode := ERROR_FILE_NOT_FOUND;
    ErrorMessage := 'Program file not found - ''' + ProgramFileName + '''';
  end;
  ProgramParameters := GetCommandTail(GetCommandLineW(), OptInd + 1);
end;

procedure ErrorDialog(const Msg: string; const ErrorCode: DWORD);
begin
  MessageBoxW(0,                                    // HWND    hWnd
    PChar(Msg + ' (' + IntToStr(ErrorCode) + ')'),  // LPCWSTR lpText
    APP_TITLE,                                      // LPCWSTR lpCaption
    MB_ICONERROR);                                  // UINT    uType
end;

var
  CommandLine: TCommandLine;  // Command line parser object
  ResultCode, ProcessExitCode: DWORD;

begin
  if (ParamCount = 0) or (ParamStr(1) = '/?') then
  begin
    Usage();
    exit;
  end;

  if not IsVistaOrLater() then
  begin
    ExitCode := ERROR_OLD_WIN_VERSION;
    ErrorDialog(GetWindowsMessage(ExitCode), ExitCode);
    exit;
  end;

  CommandLine.Parse();

  if CommandLine.Help then
  begin
    Usage();
    exit;
  end;

  // Fail if we got a command-line error
  ExitCode := CommandLine.ErrorCode;
  if ExitCode <> 0 then
  begin
    if not CommandLine.Quiet then
      ErrorDialog(CommandLine.ErrorMessage, CommandLine.ErrorCode);
    exit;
  end;

  ResultCode := ShellExec(CommandLine.ProgramFileName,  // Executable
    CommandLine.ProgramParameters,                      // Parameters
    CommandLine.WorkingDirectory,                       // WorkingDirectory
    CommandLine.WindowStyle,                            // WindowStyle
    CommandLine.Wait,                                   // Wait
    CommandLine.Quiet,                                  // Quiet
    CommandLine.Elevate,                                // Elevate
    ProcessExitCode);                                   // ProcessExitCode
  if ResultCode <> ERROR_SUCCESS then
  begin
    if not CommandLine.Quiet then
      ErrorDialog(GetWindowsMessage(ResultCode), ResultCode);
    ProcessExitCode := ERROR_CAN_NOT_COMPLETE;
  end;

  ExitCode := Integer(ProcessExitCode);
end.
