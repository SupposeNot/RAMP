# AppendCharacteristics( filename, names )
#
# `names` is a string such as "NumberOfEdges" or a list of strings such as
# [ "NumberOfEdges", "IsPolytopal" ].  Each must be the name of a GAP function
# that takes a maniplex and returns the value of that characteristic.
#
# For every data line, the maniplex is built as Maniplex( g ), where g is the
# ConnectionGroup entry of the line (found via the header).  The header gets
# ",Name" appended for each name, and each data line gets "#value" appended for
# each name.  The original file is replaced only after the whole pass succeeds.
# Prints "n/N items processed" as each row finishes.  Returns the number of
# rows processed.
AppendCharacteristics := function( filename, names )
    local funcs, tmpname, input, output, line, header, headernames, col, fields,
          m, vals, str, n, N, name, countstream, countline, i;

    if IsString( names ) then names := [ names ]; fi;
    if not IsExistingFile( filename ) then
        Error( "file does not exist: ", filename );
    fi;
    for name in names do
        if ',' in name or '#' in name then
            Error( "name must not contain ',' or '#': ", name );
        fi;
        if not IsBoundGlobal( name ) then
            Error( "no GAP function named ", name );
        fi;
    od;
    funcs := List( names, ValueGlobal );

    # number of data rows N (lines minus the header), using wc
    countline := "";
    countstream := OutputTextString( countline, true );
    Process( DirectoryCurrent( ), Filename( DirectoriesSystemPrograms( ), "wc" ),
             InputTextNone( ), countstream, [ "-l", filename ] );
    CloseStream( countstream );
    # macOS wc pads its output with leading spaces, so drop empty pieces
    N := Filtered( SplitString( countline, " \n\t" ), x -> Length( x ) > 0 );
    N := Int( N[1] ) - 1;

    tmpname := Concatenation( filename, ".tmp" );
    input  := InputTextFile( filename );
    output := OutputTextFile( tmpname, false );
    SetPrintFormattingStatus( output, false );

    header := ReadLine( input );
    if header = fail then Error( "file is empty" ); fi;
    header := Chomp( header );
    headernames := SplitString( header, "," );
    col := Position( headernames, "ConnectionGroup" );
    if col = fail then Error( "header has no ConnectionGroup column" ); fi;
    col := col + 1;   # data lines start with the maniplex descriptor, which has no header entry
    WriteAll( output, Concatenation( header, ",", JoinStringsWithSeparator( names, "," ), "\n" ) );

    n := 0;
    line := ReadLine( input );
    while line <> fail do
        line := Chomp( line );
        if Length( line ) > 0 then
            fields := SplitString( line, "#" );
            if Length( fields ) <> Length( headernames ) + 1 then
                Error( "line ", n + 2, " has ", Length( fields ),
                       " fields, expected ", Length( headernames ) + 1 );
            fi;
            m := Maniplex( EvalString( fields[ col ] ) );
            vals := "";
            for i in [ 1 .. Length( funcs ) ] do
                str := String( funcs[ i ]( m ) );
                RemoveCharacters( str, "\n\r" );
                if '#' in str then
                    Error( "value of ", names[ i ], " contains '#': ", str );
                fi;
                Append( vals, Concatenation( "#", str ) );
            od;
            WriteAll( output, Concatenation( line, vals, "\n" ) );
            n := n + 1;
            Print( "\r", n, "/", N, " items processed" );
        fi;
        line := ReadLine( input );
    od;
    Print( "\n" );
    CloseStream( input );
    CloseStream( output );
    Exec( Concatenation( "mv '", tmpname, "' '", filename, "'" ) );
    return n;
end;

AppendCharacteristic := AppendCharacteristics;
