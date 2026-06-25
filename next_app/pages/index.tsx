import React from 'react';

export default function Home() {
  React.useEffect(() => {
    const iframe = document.createElement('iframe');
    iframe.src = '/flutter_app/build/web/index.html';
    iframe.style.border = 'none';
    iframe.style.width = '100%';
    iframe.style.height = '100vh';
    document.body.appendChild(iframe);
    return () => {
      document.body.removeChild(iframe);
    };
  }, []);

  return null;
}
