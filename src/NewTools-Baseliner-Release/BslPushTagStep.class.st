"
I push the tag of my project (`tagName`) to its remote, once it is made by a `BslTagStep`. See `BslReleaseStep`.

## Examples

```
BslPushTagStep instanceClapAsV101
```
"
Class {
	#name : 'BslPushTagStep',
	#superclass : 'BslTagStep',
	#category : 'NewTools-Baseliner-Release',
	#package : 'NewTools-Baseliner-Release'
}

{ #category : 'printing' }
BslPushTagStep >> description [

	^ 'push the tag ' , tagName
]

{ #category : 'running' }
BslPushTagStep >> runWith: aReleaseRunner [

	aReleaseRunner access pushTag: tagName of: projectUrl
]
