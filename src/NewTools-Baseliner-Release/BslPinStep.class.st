"
I pin projects again in the baseline of my project: each one (`pins`, name -> `BslRepositoryDescription`) to the repository its parents declare, with the version replaced by its new tag. `repositories` answers the strings the baseline will declare. See `BslReleaseStep`.

## Examples

```
BslPinStep instancePinningCommander
```
"
Class {
	#name : 'BslPinStep',
	#superclass : 'BslReleaseStep',
	#instVars : [
		'pins'
	],
	#category : 'NewTools-Baseliner-Release',
	#package : 'NewTools-Baseliner-Release'
}

{ #category : 'instances' }
BslPinStep class >> instancePinningCommander [
	"Pin Commander to v2.0.1 in the baseline of Clap"

	<sampleInstance>
	^ self
		  project: BslReleaseNode instanceNeedingRelease
		  pins: { ('Commander' -> (BslRepositoryDescription fromString: 'github://pharo-contributions/Commander:v2.0.1/src')) }
]

{ #category : 'instance creation' }
BslPinStep class >> project: aNode pins: aCollection [
	"Pin again, in the baseline of aNode, the projects of aCollection (name -> BslRepositoryDescription naming the new tag)"

	^ (self project: aNode)
		  setPins: aCollection;
		  yourself
]

{ #category : 'printing' }
BslPinStep >> description [

	^ 'pin ' , self pinsText
]

{ #category : 'testing' }
BslPinStep >> isPin [

	^ true
]

{ #category : 'accessing' }
BslPinStep >> pins [
	"The projects pinned again, as name -> BslRepositoryDescription naming the new tag"

	^ pins
]

{ #category : 'printing' }
BslPinStep >> pinsText [
	"Clap to v1.0.1, Commander to v2.0.1"

	^ ', ' join: (pins collect: [ :each |
		   '{1} to {2}' format: {
			   each key.
			   each value version } ])
]

{ #category : 'accessing' }
BslPinStep >> repositories [
	"The new repositories, as project name -> the string the baseline will declare"

	^ pins collect: [ :each | each key -> each value asString ]
]

{ #category : 'running' }
BslPinStep >> runWith: aReleaseRunner [
	"Change the repository of each pin in the baseline at the head of my project: the document writes them there at once, in one write"

	| document |
	document := aReleaseRunner access baselineDocumentNamed: projectName of: projectUrl.
	document ifNil: [
		self error: ('BaselineOf{1} is not found at the head of {2}' format: {
			 projectName.
			 projectUrl }) ].
	document applyAll: (self repositories collect: [ :each | BslSetProjectRepository project: each key repository: each value ])
]

{ #category : 'initialization' }
BslPinStep >> setPins: aCollection [

	pins := aCollection asArray
]
