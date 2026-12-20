extends RefCounted

# Name, exterior threshold, furnishing plan, object and inspection text.
const SITES := {
	&"mart": ["Mini Mart",Vector3(-38,0,-19.45),"shop","Till receipt","One sandwich. Two coffees. Six packs of batteries. The cashier circled the time: 11:57 PM."],
	&"garage": ["Auto Repair",Vector3(37,0,-17.46),"garage","Tow sheet","Pine Rest, stall three. Owner left a suitcase in the lot. Driver says the engine was still warm."],
	&"diner": ["Diner",Vector3(-37,0,-45.5),"diner","Table for two","Two slices of pie. One coffee has a skin on it. The other is still steaming."],
	&"wash": ["Laundry",Vector3(0,0,-45.5),"wash","Lost and found","Someone pinned a motel tag to a wet coat. The pockets are full of black sand."],
	&"storage": ["Storage",Vector3(36,0,-45.5),"store","Freight label","RETURN TO OLD MILL PUMP HOUSE. The address is crossed out and replaced with a water level."],
	&"pharmacy": ["Pharmacy",Vector3(-6,0,-93.5),"shop","Dispensing book","Every prescription on the last page is for the same thing: sleeplessness. No names, just room numbers."],
	&"video": ["Video Store",Vector3(6,0,-93.5),"video","Unmarked cassette","No rental sticker. In blue ink on the spine: LAKE ROAD • TOMORROW • CAMERA 6."],
	&"grocer": ["Grocery",Vector3(34,0,-93.5),"shop","Delivery list","The school stopped ordering milk in October. Someone still signs for it every morning."],
	&"hardware": ["Hardware",Vector3(55,0,-93.5),"hardware","Bolt cutters","Short handles, freshly sharpened. These should cut the chain at Room 06."],
	&"cafe": ["Bakery",Vector3(-39,0,-93.5),"diner","Order slip","A cake for the town’s centennial. The date on the order is thirty years from now."],
	&"flats": ["Apartments",Vector3(-38,0,-120.5),"flat","Answering machine","One saved message. A woman says, ‘Take the high road. The bells mean the water’s coming.’ Then my own voice asks her to repeat it."],
	&"sheriff": ["Sheriff",Vector3(38,0,-120.5),"office","Dispatch log","11:57 PM. All units to the reservoir. Do not follow the road signs below the flood line."],
	&"chapel": ["Chapel",Vector3(-38,0,-161.5),"chapel","Bell schedule","One toll for a fire. Two for a funeral. Six for an evacuation. The bell rope has been cut."],
	&"school": ["School",Vector3(38,0,-161.5),"school","Attendance sheet","Each child drew the same house beside their name. It has a red roof and a door under the water."],
	&"pump": ["Pump House",Vector3(11,0,-202.5),"pump","Pressure gauge","The needle jumps each time the tower creaks. A plaque reads: OLD KNOLL • INUNDATED 1968."],
	&"room1": ["Room 01",Vector3(-7.81,0,-12),"room","Postcard","‘The lake is beautiful this time of year.’ The card shows a street where the lake should be."],
	&"room2": ["Room 02",Vector3(-7.81,0,-16.1),"room","Alarm clock","It’s unplugged. The second hand is moving backwards."],
	&"room3": ["Room 03",Vector3(-7.81,0,-20.2),"room","Road atlas","Someone traced a route from the diner to the water tower, over and over until the paper tore."],
	&"room4": ["Room 04",Vector3(7.81,0,-12),"room","Wet towel","There’s a smell of cold stone and deep water. The bathroom tap is dry."],
	&"room5": ["Room 05",Vector3(7.81,0,-16.1),"room","Complaint form","‘Please make the man next door stop knocking.’ Nobody has signed it."],
	&"six": ["Room 06",Vector3(7.81,0,-20.2),"room","Tape recorder","My voice, barely above a whisper: ‘If you hear this, you made it back. Find the pump house under the water tower. Don’t let them drain the lake.’"]
}

static func outside(id: StringName) -> Vector3:
	var point: Vector3 = SITES[id][1]
	if SITES[id][2] == "room":
		point.x = signf(point.x)*7.49
	else:
		point.z += 1.36
	point.y = .095
	return point
