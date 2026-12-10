import sharp from 'sharp';
for(const size of [180,192,512]) await sharp('public/dog.svg').resize(size,size).png().toFile('public/dog-'+size+'.png');
