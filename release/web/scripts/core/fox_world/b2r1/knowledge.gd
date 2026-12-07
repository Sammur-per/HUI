class_name B2KnowledgeSystem
extends RefCounted
var session:B2ExplorationSession
var _tickets:Dictionary={}
func _init(owner_session:B2ExplorationSession)->void:session=owner_session
func begin(entity_id:String,knowledge_id:String)->Dictionary:
	var approved:Dictionary=session.contracts.verified_pair(entity_id,knowledge_id)
	if approved.is_empty():return {"ok":false,"reason":"knowledge_not_human_verified"}
	if not session.has_contact(entity_id,"observe"):return {"ok":false,"reason":"observe_object_first"}
	var token:=Crypto.new().generate_random_bytes(16).hex_encode()
	_tickets[token]={"entity_id":entity_id,"knowledge_id":knowledge_id,"started":Time.get_ticks_msec()}
	return {"ok":true,"ticket":token,"source":approved.source,"review_evidence":approved.review_evidence,"text":approved.get("text","")}
func complete(ticket:String,read_confirmed:bool)->Dictionary:
	if not _tickets.has(ticket):return {"ok":false,"reason":"invalid_ticket"}
	var item:Dictionary=_tickets[ticket]
	if not read_confirmed or Time.get_ticks_msec()-int(item.started)<1000:return {"ok":false,"reason":"exploration_not_completed"}
	_tickets.erase(ticket)
	if session.contracts.verified_pair(item.entity_id,item.knowledge_id).is_empty():return {"ok":false,"reason":"review_revoked"}
	return {"ok":true,"new_event":session.record_knowledge(item.entity_id,item.knowledge_id)}
func cancel_all()->void:_tickets.clear()
