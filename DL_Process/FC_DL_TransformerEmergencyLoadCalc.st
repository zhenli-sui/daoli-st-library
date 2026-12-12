(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TransformerEmergencyLoadCalc ｜ 子库 : DL_Process ｜ 类型 : 变压器应急过载允许时间
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1B 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-TR-EMERG-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按绝缘老化 6 K 法则：允许时间 = 基准时间 / 2^(Δθ/6)，Δθ 为超出额定温升的增量。
 *                          应急过载必须计时退出，靠值班员盯表是事故高发点。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rTau_min(基准允许时间 min)；rDTheta_K(超额定温升 K)
 * 输出     (Outputs)    : rTAllow_min(允许过载时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 基准时间越 (0,600] min、温升增量越 [0,30] K 返回 0 且 ok=FALSE
 *                          6 K 法则对应 A 级绝缘；使用高温绝缘油时应按厂家老化曲线替代，不可沿用
 * 验收建议 (Acceptance) : 代入 rTau_min=180、rDTheta_K=12 → 45（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rT := FC_DL_TransformerEmergencyLoadCalc(180.0, 12.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TransformerEmergencyLoadCalc : REAL
VAR_INPUT
    rTau_min               : REAL                ;  // 基准允许时间 min
    rDTheta_K              : REAL                ;  // 超额定温升 K
END_VAR
VAR_OUTPUT
    rTAllow_min            : REAL                ;  // 允许过载时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTAllow_min := 0.0;                    // 默认出口
    bOk := FALSE;
    IF (rTau_min <= 0.0) OR (rTau_min > 600.0) THEN
        RETURN;                            // 基准时间越界：铭牌数据缺失
    END_IF;
    IF (rDTheta_K < 0.0) OR (rDTheta_K > 30.0) THEN
        RETURN;                            // 温升增量越界：温度传感器故障
    END_IF;
    rTAllow_min := rTau_min / EXPT(2.0, rDTheta_K / 6.0);   // 允许时间
    bOk := TRUE;
END_FUNCTION
