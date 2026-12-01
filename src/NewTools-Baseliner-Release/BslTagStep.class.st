"
I tag the checked-out commit of my project with my tag name (`vX.Y.Z`). See `BslReleaseStep`.

## Examples

```
BslTagStep instanceClapAsV101
```
"
Class {
	#name : 'BslTagStep',
	#superclass : 'BslReleaseStep',
	#instVars : [
		'tagName'
	],
	#category : 'NewTools-Baseliner-Release',
	#package : 'NewTools-Baseliner-Release'
}

{ #category : 'instances' }
BslTagStep class >> instanceClapAsV101 [
	"Clap, two commits after v1.0.0, released as v1.0.1"

	<sampleInstance>
	^ self project: BslReleaseNode instanceNeedingRelease tag: 'v1.0.1'
]

{ #category : 'instance creation' }
BslTagStep class >> project: aNode tag: aTagName [

	^ (self project: aNode)
		  setTagName: aTagName;
		  yourself
]

{ #category : 'printing' }
BslTagStep >> description [

	^ 'create version ' , tagName
]

{ #category : 'running' }
BslTagStep >> runWith: aReleaseRunner [

	aReleaseRunner access tag: projectUrl as: tagName
]

{ #category : 'initialization' }
BslTagStep >> setTagName: aString [

	tagName := aString
]

{ #category : 'accessing' }
BslTagStep >> tagName [

	^ tagName
]
