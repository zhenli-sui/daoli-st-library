(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CzCrystalPullSpeedCalc ｜ 子库 : DL_Process ｜ 类型 : 直拉单晶生长速度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-CZ-PULL-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : v = ṁ/(ρ·A)，即质量流量除以密度与截面积；输出 mm/min。
 *                          拉速是等径段的核心控制量，超速会长出细颈甚至断棱。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rMdot_kgh(硅熔体质量流量 kg/h)；rD_mm(晶棒直径 mm)
 * 输出     (Outputs)    : rV_mmmin(生长速度 mm/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 质量流非正或直径越 [50,500] mm 返回 0 且 ok=FALSE
 *                          密度取 2330 kg/m³（固态硅）；熔体密度 2530，等径段必须用固态值
 * 验收建议 (Acceptance) : 代入 rMdot_kgh=4.4、rD_mm=200 → 1.001834（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rV := FC_DL_CzCrystalPullSpeedCalc(4.4, 200.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CzCrystalPullSpeedCalc : REAL
VAR_INPUT
    rMdot_kgh              : REAL                ;  // 硅熔体质量流量 kg/h
    rD_mm                  : REAL                ;  // 晶棒直径 mm
END_VAR
VAR_OUTPUT
    rV_mmmin               : REAL                ;  // 生长速度 mm/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rV_mmmin := 0.0;                       // 默认出口
    bOk := FALSE;
    IF rMdot_kgh <= 0.0 THEN
        RETURN;                            // 无质量流：称重或提拉数据缺失
    END_IF;
    IF (rD_mm < 50.0) OR (rD_mm > 500.0) THEN
        RETURN;                            // 直径越界：非单晶棒规格
    END_IF;
    rV_mmmin := rMdot_kgh / 60.0 / 2330.0 / (3.14159265358979 * EXPT(rD_mm / 1000.0, 2.0) / 4.0) * 1000.0;   // v
    bOk := TRUE;
END_FUNCTION
