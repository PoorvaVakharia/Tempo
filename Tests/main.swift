import Foundation
var value = 300
for expected in [375,469,587,441,331,249,187,141,106,80,60,75] {
    value = Rule.next(value, focused: expected > value)
    precondition(value == expected)
}
for i in 60...100000 {
    for yes in [true,false] {
        precondition(Rule.next(i, focused: yes) == max(60,Int(ceil(Double(i) * (yes ? 1.25 : 0.75)))))
    }
}
var p = Presence()
for t in 0...40 { precondition(!p.sample(face:false, at:Double(t))) }
precondition(!p.sample(face:true, at:41))
for t in 42...71 { precondition(!p.sample(face:false, at:Double(t))) }
precondition(p.sample(face:false, at:72))
precondition(!p.sample(face:false, at:80))
print("Rule and presence checks passed")
