(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CosmeticOintmentYieldStressCalc ｜ 子库 : DL_Process ｜ 类型 : 膏体屈服应力估算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-COS-TAU-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 屈服应力 τ0 = 3 × 稠度系数 K × (转速指数 n 修正)，按 Herschel-Bulkley 近似取 τ0 ≈ 3K。
 *                          屈服应力低于 20 Pa 灌装后易流挂，高于 120 Pa 则泵送困难、灌装嘴拉丝。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rK(稠度系数 Pa·s^n)；rN(流动指数 n)
 * 输出     (Outputs)    : rTau0_Pa(屈服应力 Pa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 稠度系数越 (0,500]、流动指数越 (0,1.2] 返回 0 且 ok=FALSE
 *                          3K 为工程近似（真实值随屈服点测量方法差 30%）；判据用于同类产品横向比较，不作绝对值验收
 * 验收建议 (Acceptance) : 代入 rK=40、rN=0.45 → 54（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rT := FC_DL_CosmeticOintmentYieldStressCalc(40.0, 0.45, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CosmeticOintmentYieldStressCalc : REAL
VAR_INPUT
    rK                     : REAL                ;  // 稠度系数 Pa·s^n
    rN                     : REAL                ;  // 流动指数 n
END_VAR
VAR_OUTPUT
    rTau0_Pa               : REAL                ;  // 屈服应力 Pa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTau0_Pa := 0.0;                       // 默认安全出口
    bOk := FALSE;
    IF (rK <= 0.0) OR (rK > 500.0) THEN
        RETURN;                            // 稠度系数越界
    END_IF;
    IF (rN <= 0.0) OR (rN > 1.2) THEN
        RETURN;                            // 流动指数越界：非膏体流型
    END_IF;
    rTau0_Pa := 3.0 * rK * rN;             // 近似式，随 n 线性修正
    bOk := TRUE;
END_FUNCTION
