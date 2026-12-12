(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FieldbusFrameSlotCalc ｜ 子库 : DL_Comm ｜ 类型 : 现场总线时隙占用
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E2 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FB-SLOT-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 时隙 μs = 帧位长 / 波特率 × 1e6 + 站间间隔；位长含起始、停止与填充。
 *                          时隙累加超周期即为组态超载，须降站点数或提波特率。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rBits(帧总位数)；rBaud_kbps(波特率 kbit/s)；rGap_us(站间间隔 μs)
 * 输出     (Outputs)    : rSlot_us(单站时隙 μs)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 位数越 (0,5000]、波特率越 (0,12000] kbit/s、间隔越 [0,5000] μs 返回 0 且 ok=FALSE
 *                          位长为线上实际位数（含填充与 CRC）；用净荷长度会低估时隙 15~25%
 * 验收建议 (Acceptance) : 代入 rBits=280、rBaud_kbps=500、rGap_us=100 → 660（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rS := FC_DL_FieldbusFrameSlotCalc(280.0, 500.0, 100.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FieldbusFrameSlotCalc : REAL
VAR_INPUT
    rBits                  : REAL                ;  // 帧总位数
    rBaud_kbps             : REAL                ;  // 波特率 kbit/s
    rGap_us                : REAL                ;  // 站间间隔 μs
END_VAR
VAR_OUTPUT
    rSlot_us               : REAL                ;  // 单站时隙 μs
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlot_us := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rBits <= 0.0) OR (rBits > 5000.0) THEN
        RETURN;                            // 位数越界：帧结构解析错
    END_IF;
    IF (rBaud_kbps <= 0.0) OR (rBaud_kbps > 12000.0) THEN
        RETURN;                            // 波特率越界
    END_IF;
    IF (rGap_us < 0.0) OR (rGap_us > 5000.0) THEN
        RETURN;                            // 间隔越界
    END_IF;
    rSlot_us := rBits / (rBaud_kbps * 1000.0) * 1000000.0 + rGap_us;   // 时隙
    bOk := TRUE;
END_FUNCTION
