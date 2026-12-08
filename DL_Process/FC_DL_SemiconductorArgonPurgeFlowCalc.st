(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiconductorArgonPurgeFlowCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·气氛吹扫
 * 功能 (Function)       :
 *   氩气吹扫流量：按炉腔换气次数与漏率算最低吹扫量。
 *     Q[slpm] = V[L]·N[次/h]/60 + leak[sccm]/1000
 *   为什么要把漏率并进去：石英管法兰漏 15 sccm 时，仅按换气次数算的吹扫量
 *   会被漏入空气稀释，氧含量停在 20 ppm 不降，氧化层多长出 1~2 nm。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SEMI S2/S8 安全准则、SEMI M1 硅片尺寸、Deal-Grove 氧化动力学、Preston 抛光方程、GB/T 12962 硅单晶
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : N 取工艺规定换气次数；漏率由氦检给出
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fChamberVolL   : REAL                     ｜ 炉腔容积 L（5..500）
// [IN  ] fPurgePerHour  : REAL                     ｜ 换气次数 次/h（1..60）
// [IN  ] fLeakSccm      : REAL                     ｜ 实测漏率 sccm（0..500）
// [OUT ] fArgonSlpm     : REAL                     ｜ 氩气设定 slpm
// [OUT ] bOk            : BOOL                     ｜ 在常用流量带（2..50 slpm）
// [LOC ] fLeakSlpm      : REAL                     ｜ 漏率折 slpm
// 计算口径 / formula:
//   Q = V·N/60 + leak/1000（slpm）
// 调用示例 / usage:
//   r := FC_DL_SemiconductorArgonPurgeFlowCalc(fChamberVolL := 45.0, fPurgePerHour := 6.0, fLeakSccm := 15.0,
//                fArgonSlpm => 4.515, bOk => TRUE);
//   // 45 L、6 次/h、漏 15 sccm → 4.515 slpm → fArgonSlpm=4.515；bOk=TRUE
// 扫描周期 / scan:  事件触发（配方切换/换管后）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiconductorArgonPurgeFlowCalc : BOOL
VAR_INPUT
    fChamberVolL   : REAL                      ;  // 炉腔容积 L（5..500） / chamber volume
    fPurgePerHour  : REAL                      ;  // 换气次数 次/h（1..60） / air changes per hour
    fLeakSccm      : REAL                      ;  // 实测漏率 sccm（0..500） / leak rate
END_VAR
VAR_OUTPUT
    fArgonSlpm     : REAL                      ;  // 氩气设定 slpm / argon setpoint
    bOk            : BOOL                      ;  // 在常用流量带（2..50 slpm） / in normal band
END_VAR
VAR
    fLeakSlpm      : REAL                      ;  // 漏率折 slpm / leak in slpm
END_VAR
VAR CONSTANT
    SCCM_PER_SLPM             : REAL     := 1000.0           ;  // sccm 每 slpm / sccm per slpm
END_VAR
fLeakSlpm := fLeakSccm / 1000.0;
fArgonSlpm := fChamberVolL * fPurgePerHour / 60.0 + fLeakSlpm;

bOk := (fArgonSlpm >= 2.0) AND (fArgonSlpm <= 50.0);

FC_DL_SemiconductorArgonPurgeFlowCalc := bOk;
END_FUNCTION
