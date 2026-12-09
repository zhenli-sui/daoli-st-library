(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Ieee8021QbvGateFrameSchedule
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   IEEE 802.1Qbv 时间感知整形门控调度。
 *   由门控列表、当前周期时间与周期长度，算出当前时隙索引与门控掩码，
 *   供交换机按时间窗放行关键帧。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 802.1Qbv 时间感知整形器（TAS）门控列表按周期循环的调度模型
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 门控列表 1..16 项；周期长度 0..1000000 us；周期内时间 0..周期长度
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] dwGateMask        : DWORD ｜ 门控掩码，第 n 位为第 n 个时隙门状态
// [IN] iSlotCount        : DINT ｜ 时隙数
// [IN] rCycleUs          : REAL ｜ 周期长度 us
// [IN] rNowUs            : REAL ｜ 周期内时间 us
// [OUT] iSlot             : DINT ｜ 当前时隙索引
// [OUT] bGateOpen         : BOOL ｜ 当前时隙门是否开
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: slot=floor(now/cycle*count)；门状态=掩码第 slot 位
// 调用示例 / usage:
//   bOk := FC_DL_Ieee8021QbvGateFrameSchedule(16#0000000F, 4, 1000.0, 300.0, iSlot, bOpen, bOk2);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Ieee8021QbvGateFrameSchedule : BOOL
VAR_INPUT
    dwGateMask : DWORD  ; // 门控掩码，第 n 位为第 n 个时隙门状态
    iSlotCount : DINT   ; // 时隙数
    rCycleUs   : REAL   ; // 周期长度 us
    rNowUs     : REAL   ; // 周期内时间 us

END_VAR
VAR_OUTPUT
    iSlot      : DINT   ; // 当前时隙索引
    bGateOpen  : BOOL   ; // 当前时隙门是否开
    bOk        : BOOL   ; // 参数合法

END_VAR
VAR
        rPos : REAL ;  // 周期内相对位置 0..1
        dwBit : DWORD ; // 当前位掩码
END_VAR
        iSlot := 0;
        bGateOpen := FALSE;
        bOk := FALSE;
        IF (iSlotCount <= 0) OR (iSlotCount > 16) THEN
            RETURN;
        END_IF;
        IF (rCycleUs <= 0.0) OR (rNowUs < 0.0) THEN
            RETURN;
        END_IF;
        (* 周期内时间超出周期长度时按回绕处理 *)
        rPos := rNowUs / rCycleUs;
        IF rPos >= 1.0 THEN
            rPos := rPos - 1.0;
        END_IF;
        iSlot := REAL_TO_DINT(rPos * DINT_TO_REAL(iSlotCount));
        IF iSlot >= iSlotCount THEN
            iSlot := iSlotCount - 1;
        END_IF;
        (* 位提取用除法+取模，避免 SHR 对非 ANY_BIT 报 E062 *)
        dwBit := dwGateMask / (DWORD_TO_UDINT(1) * DWORD_TO_UDINT(iSlot));
        dwBit := dwBit - (dwBit / 2) * 2;
        bGateOpen := dwBit <> 0;
        bOk := TRUE;
        FC_DL_Ieee8021QbvGateFrameSchedule := TRUE;
END_FUNCTION
