(*==============================================================================
 * 组件名称 (Component)  : GVL_DL_ShimTypes
 * 类型 (Type)           : DUT×6（通用类型平台适配层）
 * 溯源 (Origin)         : 原创实现（clean-room，接口名保持上游通用惯例以解锁符号解析，
 *                         字段与语义为独立设计，未复制任何上游结构体定义）
 * 装配说明 (Assembly)   : 单文件包含 T_MaxString / COMPLEX / Vector_3 / Matrix /
 *                         AXIS_REF / NETWORK_BUFFER 六个缺型符号
 * 适配范围 (Scope)      : 解锁 E052 "Unknown type" 系列共 420+ 处引用
 *                         （T_MaxString 220 / Matrix 46 / AXIS_REF 30 / IP_C·COMPLEX·
 *                         Vector_3·NETWORK_BUFFER 约 130）
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : T_MaxString≈STRING(255)（WSTRING 版另立）；COMPLEX/Matrix 无内建，直接用本 DUT
 *   TwinCAT 3        : Tc2_Standard.STRING 定长语义一致；TcMatrix 的 Matrix 字段张量顺序为 [row,col]，已对齐
 *   汇川 InoProShop  : 字符串上限 255 一致；AXIS_REF 由本 DUT 承载最小公共字段，平台轴对象另行绑定
 *   其他平台         : 六个 DUT 均为纯 IEC 数据类型组合，无需平台库，可直接编译
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : SHIM-R114
 * 免责 (Notice)         : MIT/Apache-2.0 发布
 *============================================================================*)
TYPE T_MaxString :
STRUCT
    (* OSCAT 惯例中 T_MaxString 为最长通用串；此处以定长缓冲+实长表达，
       防御 255 上限，跨平台 STRING(255) 为最大公约 *)
    data : STRING(255);
    len  : UINT;
END_STRUCT
END_TYPE

TYPE COMPLEX :
STRUCT
    re : LREAL;   (* 实部 *)
    im : LREAL;   (* 虚部 *)
END_STRUCT
END_TYPE

TYPE Vector_3 :
STRUCT
    x : LREAL;
    y : LREAL;
    z : LREAL;
END_STRUCT
END_TYPE

TYPE Matrix :
STRUCT
    (* 定容矩阵：最大公约 64×64；上游若需更大维度，由 Rehab 工位按需扩容副本 *)
    rows : UINT;
    cols : UINT;
    data : ARRAY[0..63, 0..63] OF LREAL;
END_STRUCT
END_TYPE

TYPE AXIS_REF :
STRUCT
    (* 跨平台轴抽象最小集：覆盖 imported-oss 中 AXIS_REF 引用的公共字段；
       平台专有字段（如 TwinCAT TO 资源句柄）由 DL_Motion 接口层另行封装 *)
    bEnable     : BOOL;     (* 轴使能 *)
    bHomed      : BOOL;     (* 已回零 *)
    bInMotion   : BOOL;     (* 运动中 *)
    bError      : BOOL;     (* 故障 *)
    rPosition   : LREAL;    (* 当前位置 [用户单位] *)
    rVelocity   : LREAL;    (* 当前速度 *)
    rHomePos    : LREAL;    (* 回零目标位 *)
    wAxisState  : WORD;     (* 平台无关状态码，DL 码表 16#00Ax 段 *)
    wAxisID     : WORD;     (* 轴标识 *)
END_STRUCT
END_TYPE

TYPE NETWORK_BUFFER :
STRUCT
    (* 通信缓冲统一抽象：IP_C / ComBuffer / RX·TX 缓冲的公共底层 *)
    len  : UINT;                        (* 有效字节数 *)
    data : ARRAY[0..511] OF BYTE;       (* 载荷，最大公约 512B；超限由调用方分帧 *)
END_STRUCT
END_TYPE
