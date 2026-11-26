"
I am a Metacello project whose attributes are fixed: the baseline constructor applies the `for:do:` blocks of my attributes, whatever image I am in.

`MetacelloBaselineConstructor class>>on:project:` takes me in place of a plain `MetacelloProject`, which computes its attributes from the running image (`defaultPlatformAttributes`). Only `attributes` is redefined: it is the only message of the project the constructor uses to choose the blocks.

## Examples

```
BslProfileProject instanceGemstone
```

## Usage

Created by `BslProfile>>project` for each reading, used once by the constructor and then dropped.
"
Class {
	#name : 'BslProfileProject',
	#superclass : 'MetacelloProject',
	#instVars : [
		'fixedAttributes'
	],
	#category : 'NewTools-Baseliner-Core',
	#package : 'NewTools-Baseliner-Core'
}

{ #category : 'instance creation' }
BslProfileProject class >> attributes: aCollection [

	^ self new
		  setAttributes: aCollection;
		  yourself
]

{ #category : 'instances' }
BslProfileProject class >> instanceGemstone [

	<sampleInstance>
	^ self attributes: #( #common #gemstone )
]

{ #category : 'private' }
BslProfileProject >> attributes [
	"The attributes the for:do: blocks of a baseline are matched against: fixed, whatever image I am in"

	^ fixedAttributes
]

{ #category : 'accessing' }
BslProfileProject >> setAttributes: aCollection [

	fixedAttributes := aCollection asOrderedCollection
]
