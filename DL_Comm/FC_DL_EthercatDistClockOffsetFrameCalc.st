(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EthercatDistClockOffsetFrameCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·EtherCAT·分布式时钟
 * 功能 (Function)       :
 *   分布式时钟偏移与传播延时（四时间戳法）。
 *     delay  = [(t2−t1) + (t4−t3)] / 2
 *     offset = [(t2−t1) − (t4−t3)] / 2
 *   为什么要分开算：offset 补偿的是从站晶振与主站的静态偏差，
 *   delay 补偿的是线缆传播；把两者混为一个量，同步精度会从 100 ns 掉到 µs 级，
 *   多轴插补随即出现可见的同步误差纹路。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ETG.1000 EtherCAT 规范、IEC 61158/61784 PROFINET、RFC 7252 CoAP、RFC 7641 Observe、LoRaWAN 1.0.3 规范、EnDat 2.2 手册
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 四个时间戳由主站打点，单位 µs；只算不写寄存器
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fT1Us          : REAL                     ｜ 主站发送时刻 µs
// [IN  ] fT2Us          : REAL                     ｜ 从站接收时刻 µs
// [IN  ] fT3Us          : REAL                     ｜ 从站回送时刻 µs
// [IN  ] fT4Us          : REAL                     ｜ 主站接收时刻 µs
// [OUT ] fDelayUs       : REAL                     ｜ 传播延时 µs
// [OUT ] fOffsetUs      : REAL                     ｜ 时钟偏移 µs
// [OUT ] bOk            : BOOL                     ｜ 延时非负且合理
// [LOC ] fA             : REAL                     ｜ t2−t1
// [LOC ] fB             : REAL                     ｜ t4−t3
// 计算口径 / formula:
//   delay = ((t2−t1)+(t4−t3))/2；offset = ((t2−t1)−(t4−t3))/2
// 调用示例 / usage:
//   r := FC_DL_EthercatDistClockOffsetFrameCalc(fT1Us := 1000.0, fT2Us := 1000.5, fT3Us := 1200.5,
//                fT4Us := 1200.0, fDelayUs => 0.0, fOffsetUs => 0.5,
//                bOk => TRUE);
//   // 对称往返各 0.5 µs → 延时 0.5 µs、偏移 0 → fDelayUs=0.0；fOffsetUs=0.5；bOk=TRUE
// 扫描周期 / scan:  事件触发（每次 DC 同步测量）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EthercatDistClockOffsetFrameCalc : BOOL
VAR_INPUT
    fT1Us          : REAL                      ;  // 主站发送时刻 µs / master send
    fT2Us          : REAL                      ;  // 从站接收时刻 µs / slave receive
    fT3Us          : REAL                      ;  // 从站回送时刻 µs / slave send
    fT4Us          : REAL                      ;  // 主站接收时刻 µs / master receive
END_VAR
VAR_OUTPUT
    fDelayUs       : REAL                      ;  // 传播延时 µs / propagation delay
    fOffsetUs      : REAL                      ;  // 时钟偏移 µs / clock offset
    bOk            : BOOL                      ;  // 延时非负且合理 / delay plausible
END_VAR
VAR
    fA             : REAL                      ;  // t2−t1 / leg A
    fB             : REAL                      ;  // t4−t3 / leg B
END_VAR
VAR CONSTANT
    R159_VER                  : REAL     := 1.0              ;  // 版本占位 / version
END_VAR
fA := fT2Us - fT1Us;
fB := fT4Us - fT3Us;

fDelayUs := (fA + fB) / 2.0;
fOffsetUs := (fA - fB) / 2.0;

bOk := (fDelayUs >= 0.0) AND (fDelayUs <= 1000.0);

FC_DL_EthercatDistClockOffsetFrameCalc := bOk;
END_FUNCTION
