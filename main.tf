module "management_vpc" {


source = "./modules/network"


name = "management-vpc"


cidr = "10.10.0.0/16"



azs = [

"us-west-2a",

"us-west-2b"

]



public_subnets = [

"10.10.1.0/24",

"10.10.2.0/24"

]


}

module "development_vpc" {


source = "./modules/network"


name = "development-vpc"


cidr = "10.20.0.0/16"



azs = [

"us-west-2a",

"us-west-2b"

]



public_subnets = [

"10.20.1.0/24",

"10.20.2.0/24"

]


}

module "production_vpc" {


source = "./modules/network"


name = "production-vpc"


cidr = "10.30.0.0/16"



azs = [

"us-west-2a",

"us-west-2b"

]



public_subnets = [

"10.30.1.0/24",

"10.30.2.0/24"

]


}
