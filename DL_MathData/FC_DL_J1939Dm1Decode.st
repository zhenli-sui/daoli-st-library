(*==============================================================================
 * 组件名称 (Component)  : FC_DL_J1939Dm1Decode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·J1939 诊断报文
 * 功能 (Function)       :
 *   解码 DM1 一帧里的 2 个 DTC（每 DTC 4 字节）：SPN 19 位、FMI 5 位、
 *   OC 发生次数 7 位、CM 转换方式 1 位。位段在字节 3 中间劈开（低 3 位归 SPN、
 *   高 5 位是 FMI），按字节取整再移位必错，必须先掩码再分段。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SAE J1939-73 第 5.7.1 节
 *                         （DM1 活动诊断码格式与 DTC 位定义）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数位运算
 * 接口约定 (Contract)   : nSlot 取 1 或 2；全 0 DTC 视为空槽（bActive=FALSE）
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aByte[1..8] : DM1 数据场
//   nSlot : 1 = 前 4 字节，2 = 后 4 字节
// 计算口径 / formula:
//   SPN = b1 + b2*256 + (b3 AND 7)*65536
//   FMI = (b3 / 8) MOD 32
//   OC  = b4 AND 127 ；CM = (b4 AND 128) <> 0
// 调用示例 / usage:
//   bOk := FC_DL_J1939Dm1Decode(aByte := aDm1, nSlot := 1, nSpn => nSpn,
//           nFmi => nFmi, nOc => nOc, bActive => bAct);
// 扫描周期 / 每收到一帧 DM1 调用 2 次（两个槽位）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_J1939Dm1Decode : BOOL
VAR_INPUT
    aByte : ARRAY[1..8] OF INT;   // DM1 数据场
    nSlot : INT;                  // 1 或 2
END_VAR
VAR_OUTPUT
    nSpn    : DINT;   // 可疑参数编号 [0..524287]
    nFmi    : INT;    // 故障模式标识 [0..31]
    nOc     : INT;    // 发生次数 [0..127]
    bCm     : BOOL;   // 转换方式位
    bActive : BOOL;   // 该槽位有有效故障
END_VAR
VAR
    i : INT;
    b1 : INT;
    b2 : INT;
    b3 : INT;
    b4 : INT;
    nOfs : INT;
END_VAR

// 段 1｜预置
nSpn := 0;
nFmi := 0;
nOc := 0;
bCm := FALSE;
bActive := FALSE;

// 段 2｜守卫
IF (nSlot <> 1) AND (nSlot <> 2) THEN
    FC_DL_J1939Dm1Decode := FALSE;
    RETURN;
END_IF;
FOR i := 1 TO 8 DO
    IF (aByte[i] < 0) OR (aByte[i] > 255) THEN
        FC_DL_J1939Dm1Decode := FALSE;
        RETURN;
    END_IF;
END_FOR;

// 段 3｜取槽
nOfs := (nSlot - 1) * 4;
b1 := aByte[nOfs + 1];
b2 := aByte[nOfs + 2];
b3 := aByte[nOfs + 3];
b4 := aByte[nOfs + 4];

// 段 4｜位段拆分
nSpn := b1 + b2 * 256 + (b3 AND 7) * 65536;
nFmi := (b3 / 8) MOD 32;
nOc := b4 AND 127;
bCm := (b4 AND 128) <> 0;

// 段 5｜空槽判定
IF (nSpn <> 0) OR (nFmi <> 0) THEN
    bActive := TRUE;
END_IF;
FC_DL_J1939Dm1Decode := TRUE;
END_FUNCTION
