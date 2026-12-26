BEGIN TRANSACTION;
CREATE TABLE coord_events(sequence TEXT NOT NULL UNIQUE, time TEXT NOT NULL, entropy TEXT NOT NULL, method TEXT NOT NULL, path TEXT NOT NULL, body TEXT NOT NULL, status TEXT NOT NULL, response TEXT NOT NULL);
INSERT INTO "coord_events" VALUES('1','1798278527','255b1dff4f03a9bd2fecb9a93262e694','POST','/v1/exchange','{"request_id": "x", "subject_token": "fixture-only-root-reference-0123456789", "target_client": "worker", "audience": "coordinator", "scope": "append", "resource": "urn:outcome:resource:ledger", "expires_at": 4102444799, "depth": 0, "budget": 6, "uses": 6}','200','{"ok":true,"status":"issued","reservation":"","receipt":"","access_token":"255b1dff4f03a9bd2fecb9a93262e694","expires_in":2304166272,"issued_token_type":"urn:outcome:token-type:delegation","token_type":"N_A"}');
INSERT INTO "coord_events" VALUES('2','1798278527','b93927e91b939ba2fd8f68d5575b3aa5','POST','/v1/reserve','{"request_id": "r1", "audience": "coordinator", "scope": "append", "resource": "urn:outcome:resource:ledger", "amount": 1}','200','{"ok":true,"status":"pending","reservation":"b93927e91b939ba2fd8f68d5575b3aa5","receipt":"","access_token":"","expires_in":0,"issued_token_type":"urn:outcome:token-type:delegation","token_type":"N_A"}');
INSERT INTO "coord_events" VALUES('3','1798278527','ca245245cccf9457315cab14fa8a4209','POST','/v1/reserve','{"request_id": "r2", "audience": "coordinator", "scope": "append", "resource": "urn:outcome:resource:ledger", "amount": 2}','200','{"ok":true,"status":"pending","reservation":"ca245245cccf9457315cab14fa8a4209","receipt":"","access_token":"","expires_in":0,"issued_token_type":"urn:outcome:token-type:delegation","token_type":"N_A"}');
INSERT INTO "coord_events" VALUES('4','1798278527','8d98e1ece0255a79477f223933f9a2d9','POST','/v1/status','{"request_id": "s0", "reservation": "b93927e91b939ba2fd8f68d5575b3aa5"}','200','{"ok":true,"status":"pending","reservation":"b93927e91b939ba2fd8f68d5575b3aa5","receipt":"","access_token":"","expires_in":0,"issued_token_type":"urn:outcome:token-type:delegation","token_type":"N_A"}');
INSERT INTO "coord_events" VALUES('5','1798278527','812c0019bdbbe59da6c5361ab445a202','POST','/v1/status','{"request_id": "s1", "reservation": "b93927e91b939ba2fd8f68d5575b3aa5"}','200','{"ok":true,"status":"pending","reservation":"b93927e91b939ba2fd8f68d5575b3aa5","receipt":"","access_token":"","expires_in":0,"issued_token_type":"urn:outcome:token-type:delegation","token_type":"N_A"}');
INSERT INTO "coord_events" VALUES('6','1798278527','5617a24a73beecce0eeb3283efc23e92','POST','/v1/status','{"request_id": "s2", "reservation": "b93927e91b939ba2fd8f68d5575b3aa5"}','200','{"ok":true,"status":"pending","reservation":"b93927e91b939ba2fd8f68d5575b3aa5","receipt":"","access_token":"","expires_in":0,"issued_token_type":"urn:outcome:token-type:delegation","token_type":"N_A"}');
INSERT INTO "coord_events" VALUES('7','1798278527','3a6513f80a43fabd957f0cad14f8d524','POST','/v1/commit','{"request_id": "c1", "reservation": "b93927e91b939ba2fd8f68d5575b3aa5"}','200','{"ok":true,"status":"committed","reservation":"b93927e91b939ba2fd8f68d5575b3aa5","receipt":"b93927e91b939ba2fd8f68d5575b3aa5","access_token":"","expires_in":0,"issued_token_type":"urn:outcome:token-type:delegation","token_type":"N_A"}');
INSERT INTO "coord_events" VALUES('8','1798278527','f20895b1a50dab2d5faf067c8dda842b','POST','/v1/status','{"request_id": "s9", "reservation": "b93927e91b939ba2fd8f68d5575b3aa5"}','200','{"ok":true,"status":"committed","reservation":"b93927e91b939ba2fd8f68d5575b3aa5","receipt":"b93927e91b939ba2fd8f68d5575b3aa5","access_token":"","expires_in":0,"issued_token_type":"urn:outcome:token-type:delegation","token_type":"N_A"}');
INSERT INTO "coord_events" VALUES('9','1798278527','83eea1b556e2c5ec5ab0365571fddc7e','POST','/v1/commit','{"request_id": "c2", "reservation": "b93927e91b939ba2fd8f68d5575b3aa5"}','200','{"ok":true,"status":"committed","reservation":"b93927e91b939ba2fd8f68d5575b3aa5","receipt":"b93927e91b939ba2fd8f68d5575b3aa5","access_token":"","expires_in":0,"issued_token_type":"urn:outcome:token-type:delegation","token_type":"N_A"}');
INSERT INTO "coord_events" VALUES('10','1798278527','745b78ab32080ffcdd1eca0b180a822c','POST','/v1/release','{"request_id": "l1", "reservation": "ca245245cccf9457315cab14fa8a4209"}','200','{"ok":true,"status":"released","reservation":"ca245245cccf9457315cab14fa8a4209","receipt":"","access_token":"","expires_in":0,"issued_token_type":"urn:outcome:token-type:delegation","token_type":"N_A"}');
INSERT INTO "coord_events" VALUES('11','1798278527','0b870b6c4ba9f2e4e77cc801262b500e','POST','/v1/release','{"request_id": "l2", "reservation": "ca245245cccf9457315cab14fa8a4209"}','200','{"ok":true,"status":"released","reservation":"ca245245cccf9457315cab14fa8a4209","receipt":"","access_token":"","expires_in":0,"issued_token_type":"urn:outcome:token-type:delegation","token_type":"N_A"}');
INSERT INTO "coord_events" VALUES('12','1798278527','f442ce6ce33b450682bee886e622d5e2','POST','/v1/reserve','{"request_id": "r3", "audience": "coordinator", "scope": "append", "resource": "urn:outcome:resource:ledger", "amount": 3}','200','{"ok":true,"status":"pending","reservation":"f442ce6ce33b450682bee886e622d5e2","receipt":"","access_token":"","expires_in":0,"issued_token_type":"urn:outcome:token-type:delegation","token_type":"N_A"}');
INSERT INTO "coord_events" VALUES('13','1798278527','b9fc5e5aba3bf2ae5201e16f7f14fa37','POST','/v1/status','{"request_id": "s10", "reservation": "f442ce6ce33b450682bee886e622d5e2"}','200','{"ok":true,"status":"pending","reservation":"f442ce6ce33b450682bee886e622d5e2","receipt":"","access_token":"","expires_in":0,"issued_token_type":"urn:outcome:token-type:delegation","token_type":"N_A"}');
INSERT INTO "coord_events" VALUES('14','1798278527','fc77c0f14f91662a3ff3de0984985752','POST','/v1/revoke','{"request_id": "v1", "token": "255b1dff4f03a9bd2fecb9a93262e694"}','200','{"ok":true,"status":"revoked","reservation":"","receipt":"","access_token":"","expires_in":0,"issued_token_type":"urn:outcome:token-type:delegation","token_type":"N_A"}');
INSERT INTO "coord_events" VALUES('15','1798278527','b1e81ba168693dcfcf7ab25df4e1d387','POST','/v1/revoke','{"request_id": "v2", "token": "255b1dff4f03a9bd2fecb9a93262e694"}','200','{"ok":true,"status":"revoked","reservation":"","receipt":"","access_token":"","expires_in":0,"issued_token_type":"urn:outcome:token-type:delegation","token_type":"N_A"}');
INSERT INTO "coord_events" VALUES('16','1798278527','cf994976e06f08b927cb05fd684aa928','POST','/v1/status','{"request_id": "s11", "reservation": "f442ce6ce33b450682bee886e622d5e2"}','200','{"ok":true,"status":"released","reservation":"f442ce6ce33b450682bee886e622d5e2","receipt":"","access_token":"","expires_in":0,"issued_token_type":"urn:outcome:token-type:delegation","token_type":"N_A"}');
CREATE TABLE coord_headers(event INTEGER NOT NULL, ordinal INTEGER NOT NULL, name TEXT NOT NULL, value TEXT NOT NULL, PRIMARY KEY(event, ordinal));
INSERT INTO "coord_headers" VALUES(1,0,'host','127.0.0.1:18410');
INSERT INTO "coord_headers" VALUES(1,1,'accept-encoding','identity');
INSERT INTO "coord_headers" VALUES(1,2,'content-length','256');
INSERT INTO "coord_headers" VALUES(1,3,'content-type','application/json');
INSERT INTO "coord_headers" VALUES(1,4,'authorization','Bearer fixture-only-owner-0123456789');
INSERT INTO "coord_headers" VALUES(1,5,'x-unread','kept by the first release');
INSERT INTO "coord_headers" VALUES(2,0,'host','127.0.0.1:18410');
INSERT INTO "coord_headers" VALUES(2,1,'accept-encoding','identity');
INSERT INTO "coord_headers" VALUES(2,2,'content-length','122');
INSERT INTO "coord_headers" VALUES(2,3,'content-type','application/json');
INSERT INTO "coord_headers" VALUES(2,4,'authorization','Bearer fixture-only-worker-0123456789');
INSERT INTO "coord_headers" VALUES(2,5,'x-unread','kept by the first release');
INSERT INTO "coord_headers" VALUES(2,6,'x-outcome-grant','255b1dff4f03a9bd2fecb9a93262e694');
INSERT INTO "coord_headers" VALUES(3,0,'host','127.0.0.1:18410');
INSERT INTO "coord_headers" VALUES(3,1,'accept-encoding','identity');
INSERT INTO "coord_headers" VALUES(3,2,'content-length','122');
INSERT INTO "coord_headers" VALUES(3,3,'content-type','application/json');
INSERT INTO "coord_headers" VALUES(3,4,'authorization','Bearer fixture-only-worker-0123456789');
INSERT INTO "coord_headers" VALUES(3,5,'x-unread','kept by the first release');
INSERT INTO "coord_headers" VALUES(3,6,'x-outcome-grant','255b1dff4f03a9bd2fecb9a93262e694');
INSERT INTO "coord_headers" VALUES(4,0,'host','127.0.0.1:18410');
INSERT INTO "coord_headers" VALUES(4,1,'accept-encoding','identity');
INSERT INTO "coord_headers" VALUES(4,2,'content-length','71');
INSERT INTO "coord_headers" VALUES(4,3,'content-type','application/json');
INSERT INTO "coord_headers" VALUES(4,4,'authorization','Bearer fixture-only-worker-0123456789');
INSERT INTO "coord_headers" VALUES(4,5,'x-unread','kept by the first release');
INSERT INTO "coord_headers" VALUES(5,0,'host','127.0.0.1:18410');
INSERT INTO "coord_headers" VALUES(5,1,'accept-encoding','identity');
INSERT INTO "coord_headers" VALUES(5,2,'content-length','71');
INSERT INTO "coord_headers" VALUES(5,3,'content-type','application/json');
INSERT INTO "coord_headers" VALUES(5,4,'authorization','Bearer fixture-only-worker-0123456789');
INSERT INTO "coord_headers" VALUES(5,5,'x-unread','kept by the first release');
INSERT INTO "coord_headers" VALUES(6,0,'host','127.0.0.1:18410');
INSERT INTO "coord_headers" VALUES(6,1,'accept-encoding','identity');
INSERT INTO "coord_headers" VALUES(6,2,'content-length','71');
INSERT INTO "coord_headers" VALUES(6,3,'content-type','application/json');
INSERT INTO "coord_headers" VALUES(6,4,'authorization','Bearer fixture-only-worker-0123456789');
INSERT INTO "coord_headers" VALUES(6,5,'x-unread','kept by the first release');
INSERT INTO "coord_headers" VALUES(7,0,'host','127.0.0.1:18410');
INSERT INTO "coord_headers" VALUES(7,1,'accept-encoding','identity');
INSERT INTO "coord_headers" VALUES(7,2,'content-length','71');
INSERT INTO "coord_headers" VALUES(7,3,'content-type','application/json');
INSERT INTO "coord_headers" VALUES(7,4,'authorization','Bearer fixture-only-worker-0123456789');
INSERT INTO "coord_headers" VALUES(7,5,'x-unread','kept by the first release');
INSERT INTO "coord_headers" VALUES(8,0,'host','127.0.0.1:18410');
INSERT INTO "coord_headers" VALUES(8,1,'accept-encoding','identity');
INSERT INTO "coord_headers" VALUES(8,2,'content-length','71');
INSERT INTO "coord_headers" VALUES(8,3,'content-type','application/json');
INSERT INTO "coord_headers" VALUES(8,4,'authorization','Bearer fixture-only-worker-0123456789');
INSERT INTO "coord_headers" VALUES(8,5,'x-unread','kept by the first release');
INSERT INTO "coord_headers" VALUES(9,0,'host','127.0.0.1:18410');
INSERT INTO "coord_headers" VALUES(9,1,'accept-encoding','identity');
INSERT INTO "coord_headers" VALUES(9,2,'content-length','71');
INSERT INTO "coord_headers" VALUES(9,3,'content-type','application/json');
INSERT INTO "coord_headers" VALUES(9,4,'authorization','Bearer fixture-only-worker-0123456789');
INSERT INTO "coord_headers" VALUES(9,5,'x-unread','kept by the first release');
INSERT INTO "coord_headers" VALUES(10,0,'host','127.0.0.1:18410');
INSERT INTO "coord_headers" VALUES(10,1,'accept-encoding','identity');
INSERT INTO "coord_headers" VALUES(10,2,'content-length','71');
INSERT INTO "coord_headers" VALUES(10,3,'content-type','application/json');
INSERT INTO "coord_headers" VALUES(10,4,'authorization','Bearer fixture-only-worker-0123456789');
INSERT INTO "coord_headers" VALUES(10,5,'x-unread','kept by the first release');
INSERT INTO "coord_headers" VALUES(11,0,'host','127.0.0.1:18410');
INSERT INTO "coord_headers" VALUES(11,1,'accept-encoding','identity');
INSERT INTO "coord_headers" VALUES(11,2,'content-length','71');
INSERT INTO "coord_headers" VALUES(11,3,'content-type','application/json');
INSERT INTO "coord_headers" VALUES(11,4,'authorization','Bearer fixture-only-worker-0123456789');
INSERT INTO "coord_headers" VALUES(11,5,'x-unread','kept by the first release');
INSERT INTO "coord_headers" VALUES(12,0,'host','127.0.0.1:18410');
INSERT INTO "coord_headers" VALUES(12,1,'accept-encoding','identity');
INSERT INTO "coord_headers" VALUES(12,2,'content-length','122');
INSERT INTO "coord_headers" VALUES(12,3,'content-type','application/json');
INSERT INTO "coord_headers" VALUES(12,4,'authorization','Bearer fixture-only-worker-0123456789');
INSERT INTO "coord_headers" VALUES(12,5,'x-unread','kept by the first release');
INSERT INTO "coord_headers" VALUES(12,6,'x-outcome-grant','255b1dff4f03a9bd2fecb9a93262e694');
INSERT INTO "coord_headers" VALUES(13,0,'host','127.0.0.1:18410');
INSERT INTO "coord_headers" VALUES(13,1,'accept-encoding','identity');
INSERT INTO "coord_headers" VALUES(13,2,'content-length','72');
INSERT INTO "coord_headers" VALUES(13,3,'content-type','application/json');
INSERT INTO "coord_headers" VALUES(13,4,'authorization','Bearer fixture-only-worker-0123456789');
INSERT INTO "coord_headers" VALUES(13,5,'x-unread','kept by the first release');
INSERT INTO "coord_headers" VALUES(14,0,'host','127.0.0.1:18410');
INSERT INTO "coord_headers" VALUES(14,1,'accept-encoding','identity');
INSERT INTO "coord_headers" VALUES(14,2,'content-length','65');
INSERT INTO "coord_headers" VALUES(14,3,'content-type','application/json');
INSERT INTO "coord_headers" VALUES(14,4,'authorization','Bearer fixture-only-owner-0123456789');
INSERT INTO "coord_headers" VALUES(14,5,'x-unread','kept by the first release');
INSERT INTO "coord_headers" VALUES(15,0,'host','127.0.0.1:18410');
INSERT INTO "coord_headers" VALUES(15,1,'accept-encoding','identity');
INSERT INTO "coord_headers" VALUES(15,2,'content-length','65');
INSERT INTO "coord_headers" VALUES(15,3,'content-type','application/json');
INSERT INTO "coord_headers" VALUES(15,4,'authorization','Bearer fixture-only-owner-0123456789');
INSERT INTO "coord_headers" VALUES(15,5,'x-unread','kept by the first release');
INSERT INTO "coord_headers" VALUES(16,0,'host','127.0.0.1:18410');
INSERT INTO "coord_headers" VALUES(16,1,'accept-encoding','identity');
INSERT INTO "coord_headers" VALUES(16,2,'content-length','72');
INSERT INTO "coord_headers" VALUES(16,3,'content-type','application/json');
INSERT INTO "coord_headers" VALUES(16,4,'authorization','Bearer fixture-only-worker-0123456789');
INSERT INTO "coord_headers" VALUES(16,5,'x-unread','kept by the first release');
CREATE TABLE ol_meta(key TEXT PRIMARY KEY, value TEXT NOT NULL);
INSERT INTO "ol_meta" VALUES('coord_config','{
 "credentials": [
  {
   "secret": "Bearer fixture-only-owner-0123456789",
   "principal": "owner"
  },
  {
   "secret": "Bearer fixture-only-worker-0123456789",
   "principal": "worker"
  }
 ],
 "edges": [
  {
   "from": "owner",
   "to": "worker"
  }
 ],
 "roots": [
  {
   "id": "fixture-only-root-reference-0123456789",
   "subject": "user",
   "tenant": "tenant",
   "actor": "owner",
   "audience": "coordinator",
   "scope": "append",
   "resource": "urn:outcome:resource:ledger",
   "expires_at": 4102444800,
   "depth": 2,
   "budget": 9,
   "uses": 9
  }
 ]
}
');
INSERT INTO "ol_meta" VALUES('coord_genesis_time','1798278527');
COMMIT;
