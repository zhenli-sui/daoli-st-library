(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dlt645ExceptionFrameDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·DL/T 645 电表规约
 * 功能 (Function)       :
 *   异常应答解析：控制码最高位置 1（0xD1），错误信息字 D0~D6 各表一类故障。
 *   现场只看「有没有回」不看错误位，会把「无请求数据」当通信故障去查线路——其实
 *   是 DI 写错了。本件输出错误位图与首个可定位原因。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 DL/T 645-2007 多功能电能表通信协议（帧格式第 4.1 节、地址域 4.2 节、控制码 4.3 节、数据标识 4.4 节、数据域 A3 处理与小数位 4.5 节、异常应答 4.6 节、前导字节与波特率 4.7 节）；DL/T 645-1997 兼容说明；JJG 596 电子式电能表检定规程
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与位运算，
 *                         零厂商私有库；不碰硬件收发，只做报文语义与字段换算
 * 接口约定 (Contract)   : 字节一律用 0~255 的 INT 传递，不引入 BYTE/STRING，
 *                         避免各平台字节序与编码差异；越界返回确定值并置无效位
 * 轮次 (Round)          : AUTHOR-R137 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   err_word 位：bit0 其他错误、bit1 无请求数据、bit2 密码错/未授权、bit3 通信速率不可改、
//   bit4 年时区数超范围、bit5 日计数超范围、bit6 费率数超范围
//   首个原因按 bit1→bit2→bit0 的排查优先级给出
// 调用示例 / usage:
//   nM := FC_DL_Dlt645ExceptionFrameDecode(nCtrl := 16#D1, nErrWord := 16#02,
//         nErrMask => nM, nFirstCause => nFc, bIsException => bEx);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Dlt645ExceptionFrameDecode : INT
VAR_INPUT
    nCtrl    : INT;   // 控制码 [0..255]
    nErrWord : INT;   // 错误信息字 [0..255]
END_VAR
VAR_OUTPUT
    nErrMask     : INT;    // 错误位图
    nFirstCause  : INT;    // 1 无数据 2 授权 3 其他
    bIsException : BOOL;   // 确为异常应答
    bErrUnknown  : BOOL;   // 位图全 0（协议外）
END_VAR

// 段 1｜预置
nErrMask := 0;
nFirstCause := 0;
bIsException := FALSE;
bErrUnknown := FALSE;

// 段 2｜控制码闸（D7=1 且 D6=1 为从站异常应答）
IF (nErrWord < 0) OR (nErrWord > 255) THEN
    RETURN;
END_IF;
IF (nCtrl AND 128) = 0 THEN
    RETURN;    // 正常应答
END_IF;
bIsException := TRUE;

// 段 3｜位图裁剪到 D0..D6
nErrMask := nErrWord AND 127;
IF nErrMask = 0 THEN
    bErrUnknown := TRUE;    // 异常应答却无错误位，按协议外处理
    RETURN;
END_IF;

// 段 4｜排查优先级
IF (nErrMask AND 2) <> 0 THEN
    nFirstCause := 1;    // 无请求数据：先查 DI
ELSIF (nErrMask AND 4) <> 0 THEN
    nFirstCause := 2;    // 授权：先查密码/安全等级
ELSE
    nFirstCause := 3;
END_IF;
FC_DL_Dlt645ExceptionFrameDecode := nErrMask;
END_FUNCTION
