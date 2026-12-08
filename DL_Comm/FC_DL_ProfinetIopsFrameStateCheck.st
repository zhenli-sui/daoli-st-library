(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProfinetIopsFrameStateCheck
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·PROFINET·IOPS
 * 功能 (Function)       :
 *   PROFINET IOPS（Provider Status）字节判定。
 *     0x80 = GOOD，0x00~0x7F = BAD，其余保留。
 *   IOPS 比数据本身更重要：IOPS=BAD 时数据区是上一周期的陈旧值，
 *   只看数值会拿几百毫秒前的压力去做联锁，等于没有联锁。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ETG.1000 EtherCAT 规范、IEC 61158/61784 PROFINET、RFC 7252 CoAP、RFC 7641 Observe、LoRaWAN 1.0.3 规范、EnDat 2.2 手册
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : iOps 取 IO 数据前面的状态字节；只判不写
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] iOps           : INT                      ｜ IOPS 字节（0..255）
// [IN  ] bDataValid     : BOOL                     ｜ 数据区自检通过
// [OUT ] bGood          : BOOL                     ｜ 提供者状态良好
// [OUT ] iStateCode     : INT                      ｜ 0 好 / 1 坏 / 2 保留
// [LOC ] iO             : INT                      ｜ 限幅字节
// 计算口径 / formula:
//   good = (iOps = 128)；stateCode 0 好 / 1 坏 / 2 保留
// 调用示例 / usage:
//   r := FC_DL_ProfinetIopsFrameStateCheck(iOps := 128, bDataValid := TRUE, bGood => TRUE,
//                iStateCode => 0);
//   // IOPS=0x80、数据自检通过 → 良好，状态码 0 → bGood=TRUE；iStateCode=0
// 扫描周期 / scan:  每周期调用（随 IO 刷新）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ProfinetIopsFrameStateCheck : BOOL
VAR_INPUT
    iOps           : INT                       ;  // IOPS 字节（0..255） / IOPS byte
    bDataValid     : BOOL                      ;  // 数据区自检通过 / data valid
END_VAR
VAR_OUTPUT
    bGood          : BOOL                      ;  // 提供者状态良好 / good
    iStateCode     : INT                       ;  // 0 好 / 1 坏 / 2 保留 / state code
END_VAR
VAR
    iO             : INT                       ;  // 限幅字节 / clamped byte
END_VAR
VAR CONSTANT
    IOPS_GOOD                 : INT      := 128              ;  // GOOD 值 / good value
END_VAR
iO := iOps;
IF iO < 0 THEN iO := 0; END_IF;
IF iO > 255 THEN iO := 255; END_IF;

IF iO = 128 THEN
    iStateCode := 0;
    bGood := bDataValid;
ELSIF iO < 128 THEN
    iStateCode := 1;
    bGood := FALSE;
ELSE
    iStateCode := 2;
    bGood := FALSE;
END_IF;

FC_DL_ProfinetIopsFrameStateCheck := bGood;
END_FUNCTION
