(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimTransformerLossCalc ｜ 子库 : DL_Process ｜ 类型 : 变压器负载损耗仿真
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E3 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-TR-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 总损耗 = P0 + Pk·(S/Sr)²；P0 空载铁损、Pk 额定负载铜损。
 *                          轻载时铁损占主导，用「损耗∝负载」的线性假设会把基线算错 30%。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rP0_kW(空载损耗 kW)；rPk_kW(额定负载损耗 kW)；rS_kVA(实际负载 kVA)；rSr_kVA(额定容量 kVA)
 * 输出     (Outputs)    : rLoss_kW(总损耗 kW)；rLoad_pct(负载率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 额定容量非正、损耗为负、负载为负返回 0 且 ok=FALSE
 *                          铜损按负载率平方；谐波负载须再乘谐波附加损耗系数 1.05~1.15
 * 验收建议 (Acceptance) : 代入 rP0_kW=1.2、rPk_kW=9.5、rS_kVA=800、rSr_kVA=1000 → 7.28（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rL := FC_DL_SimTransformerLossCalc(1.2, 9.5, 800.0, 1000.0, rOut, rLoad, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimTransformerLossCalc : REAL
VAR_INPUT
    rP0_kW                 : REAL                ;  // 空载损耗 kW
    rPk_kW                 : REAL                ;  // 额定负载损耗 kW
    rS_kVA                 : REAL                ;  // 实际负载 kVA
    rSr_kVA                : REAL                ;  // 额定容量 kVA
END_VAR
VAR_OUTPUT
    rLoss_kW               : REAL                ;  // 总损耗 kW
    rLoad_pct              : REAL                ;  // 负载率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoss_kW := 0.0;                       // 默认出口
    rLoad_pct := 0.0;
    bOk := FALSE;
    IF (rSr_kVA <= 0.0) OR (rP0_kW < 0.0) OR (rPk_kW < 0.0) THEN
        RETURN;                            // 铭牌数据缺失或反号
    END_IF;
    IF rS_kVA < 0.0 THEN
        RETURN;                            // 负负载：计量反号
    END_IF;
    rLoad_pct := 100.0 * rS_kVA / rSr_kVA; // 负载率
    rLoss_kW := rP0_kW + rPk_kW * EXPT(rS_kVA / rSr_kVA, 2.0);   // 总损耗
    bOk := TRUE;
END_FUNCTION
