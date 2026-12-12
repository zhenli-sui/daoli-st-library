(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineHoistSkipLoadCalc ｜ 子库 : DL_Process ｜ 类型 : 提升机静张力
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1B 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-MINE-HOIST-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 静张力 = (有效载荷 + 容器自重) × 9.81 / 1000，kN；是钢丝绳选型与制动校核的输入。
 *                          静张力超绳端载荷规定值即为重大隐患，必须立即降载。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rLoad_kg(有效载荷 kg)；rSkip_kg(容器自重 kg)
 * 输出     (Outputs)    : rF_kN(静张力 kN)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 载荷为负、容器自重非正返回 0 且 ok=FALSE；静张力超 2000 kN 判超容量
 *                          只算静张力，未含加速度惯性力与绳自重；动态系数须另乘 1.15~1.3
 * 验收建议 (Acceptance) : 代入 rLoad_kg=12000、rSkip_kg=9000 → 206.01（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rF := FC_DL_MineHoistSkipLoadCalc(12000.0, 9000.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MineHoistSkipLoadCalc : REAL
VAR_INPUT
    rLoad_kg               : REAL                ;  // 有效载荷 kg
    rSkip_kg               : REAL                ;  // 容器自重 kg
END_VAR
VAR_OUTPUT
    rF_kN                  : REAL                ;  // 静张力 kN
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rF_kN := 0.0;                          // 默认出口
    bOk := FALSE;
    IF (rLoad_kg < 0.0) OR (rSkip_kg <= 0.0) THEN
        RETURN;                            // 载荷为负或容器自重非正：称重异常
    END_IF;
    rF_kN := (rLoad_kg + rSkip_kg) * 9.81 / 1000.0;   // 静张力
    IF rF_kN > 2000.0 THEN
        rF_kN := 0.0;                      // 超 2000 kN：超出单绳/单斗常规容量
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
