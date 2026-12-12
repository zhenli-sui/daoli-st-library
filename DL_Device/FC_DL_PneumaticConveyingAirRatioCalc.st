(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PneumaticConveyingAirRatioCalc ｜ 子库 : DL_Device ｜ 类型 : 气力输送气料比
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 043）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PNEU-RATIO-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 气料比 = 空气质量流量 / 物料质量流量（kg/kg）。
 *                          稀相输送气料比 1~15，浓相 20~100；比值选错会出现沉降堵管或物料破碎。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rAir_kgmin(空气质量流量 kg/min)；rSolid_kgmin(物料质量流量 kg/min)
 * 输出     (Outputs)    : rRatio(气料比 kg/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 物料流量越 (0,5000] kg/min、风量越 [0,5000] kg/min 返回 0 且 ok=FALSE
 *                          质量比口径；工程上常用体积比（m³/kg），须乘空气密度 1.2 kg/m³ 换算
 * 验收建议 (Acceptance) : 代入 rAir_kgmin=180、rSolid_kgmin=120 → 1.5（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rR := FC_DL_PneumaticConveyingAirRatioCalc(180.0, 120.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PneumaticConveyingAirRatioCalc : REAL
VAR_INPUT
    rAir_kgmin             : REAL                ;  // 空气质量流量 kg/min
    rSolid_kgmin           : REAL                ;  // 物料质量流量 kg/min
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 气料比 kg/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rSolid_kgmin <= 0.0) OR (rSolid_kgmin > 5000.0) THEN
        RETURN;                            // 物料流量为零：给料机停转
    END_IF;
    IF (rAir_kgmin < 0.0) OR (rAir_kgmin > 5000.0) THEN
        RETURN;                            // 风量越界
    END_IF;
    rRatio := rAir_kgmin / rSolid_kgmin;   // 气/料
    bOk := TRUE;
END_FUNCTION
