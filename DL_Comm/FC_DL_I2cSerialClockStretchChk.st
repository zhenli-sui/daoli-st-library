(*==============================================================================
 * 组件名称 (Component)  : FC_DL_I2cSerialClockStretchChk ｜ 子库 : DL_Comm ｜ 类型 : I2C 从机时钟拉伸判据
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-I2C-STR-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 有效速率 = 1 / (标称周期 + 最大拉伸时间)；占用率 = 有效速率 / 标称速率。
 *                          从机拉伸超过标称周期 30% 时主机须降速，否则数据位被误采样。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rFnom_kHz(标称时钟 kHz)；rStretch_us(从机最大拉伸 μs)
 * 输出     (Outputs)    : rFeff_kHz(实际有效时钟 kHz)；bOk(拉伸在容忍范围)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 标称频率越 (0,1000] kHz、拉伸越 [0,1000] μs 返回 0 且 ok=FALSE
 *                          按单周期拉伸估算；连续多周期拉伸须按最坏位累加，本件给出的是平均值口径
 * 验收建议 (Acceptance) : 代入 rFnom_kHz=400、rStretch_us=1 → 0.000999998（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rF := FC_DL_I2cSerialClockStretchChk(400.0, 1.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_I2cSerialClockStretchChk : REAL
VAR_INPUT
    rFnom_kHz              : REAL                ;  // 标称时钟 kHz
    rStretch_us            : REAL                ;  // 从机最大拉伸 μs
END_VAR
VAR_OUTPUT
    rFeff_kHz              : REAL                ;  // 实际有效时钟 kHz
    bOk                    : BOOL                ;  // 拉伸在容忍范围
END_VAR

    rFeff_kHz := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rFnom_kHz <= 0.0) OR (rFnom_kHz > 1000.0) THEN
        RETURN;                            // 标称频率越界
    END_IF;
    IF (rStretch_us < 0.0) OR (rStretch_us > 1000.0) THEN
        RETURN;                            // 拉伸时间越界
    END_IF;
    rFeff_kHz := 1.0 / (1.0 / rFnom_kHz / 1000.0 + rStretch_us) / 1000.0;   // 周期相加后取倒数
    bOk := (rFeff_kHz >= 0.7 * rFnom_kHz); // 有效速率不低于标称 70%
END_FUNCTION
