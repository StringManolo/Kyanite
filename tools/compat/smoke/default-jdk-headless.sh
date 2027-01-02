echo 'public class A { public static void main(String[] a) { System.out.println(6 * 7); } }' > A.java
javac A.java
java -cp . A | grep -x 42
