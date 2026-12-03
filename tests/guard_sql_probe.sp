// Server-console probe for an isolated DEV database initialized by L4D2 Guard SQL.
#include <sourcemod>

public void OnPluginStart()
{
    RegServerCmd("sm_pg_guard_probe_write", ProbeWrite);
}

public Action ProbeWrite(int args)
{
    char error[512];
    Database db = SQL_Connect("pgsql_probe", false, error, sizeof(error));
    if (db == null)
    {
        PrintToServer("PostgreSQL probe connection failed: %s", error);
        return Plugin_Handled;
    }

    static const char insert[] = "INSERT INTO guard_detections "
        ... "(name,steamid,ip,cheat,timestamp,detection,pos1,pos2,pos3,ang1,ang2,ang3,map,team,weapon,"
        ... "data1,data2,latency_inc,latency_out,loss_inc,loss_out,choke_inc,choke_out,"
        ... "connection_ticktime,game_ticktime,guard_version) VALUES "
        ... "('pgsql-dev-fixture','fixture','127.0.0.1','pgsql_tls_probe',0,1,0,0,0,0,0,0,"
        ... "'c1m1_hotel',0,'fixture',0,0,0,0,0,0,0,0,0,0,'dev-fixture')";
    bool inserted = SQL_FastQuery(db, "BEGIN") && SQL_FastQuery(db, insert)
        && SQL_GetAffectedRows(db) == 1;
    if (!inserted)
    {
        SQL_GetError(db, error, sizeof(error));
        PrintToServer("PostgreSQL probe write failed: %s", error);
    }
    bool rolledBack = SQL_FastQuery(db, "ROLLBACK");
    if (inserted && rolledBack)
        PrintToServer("PostgreSQL probe: inserted one row and rolled back");
    delete db;
    return Plugin_Handled;
}
