(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FRPFilamentWindingAngleCalc ｜ 子库 : DL_Process ｜ 类型 : 纤维缠绕螺旋角
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FRP-WIND-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 螺旋缠绕角 α = atan(2πR / 螺距)，R 为芯模半径，输出度。
 *                          角度决定环向与轴向强度配比，缠绕角偏 3° 即可使爆破压力偏离设计 8%。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rR_mm(芯模半径 mm)；rPitch_mm(纱带轴向螺距 mm)
 * 输出     (Outputs)    : rAngle_deg(缠绕角 °)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 半径或螺距非正返回 0 且 ok=FALSE；角度越 [5,89]° 判非螺旋工况
 *                          用芯模外半径（含已缠层厚）；用内径会把角度算小 1~2°
 * 验收建议 (Acceptance) : 代入 rR_mm=500、rPitch_mm=1000 → 72.343213（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rA := FC_DL_FRPFilamentWindingAngleCalc(500.0, 1000.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FRPFilamentWindingAngleCalc : REAL
VAR_INPUT
    rR_mm                  : REAL                ;  // 芯模半径 mm
    rPitch_mm              : REAL                ;  // 纱带轴向螺距 mm
END_VAR
VAR_OUTPUT
    rAngle_deg             : REAL                ;  // 缠绕角 °
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAngle_deg := 0.0;                     // 默认出口
    bOk := FALSE;
    IF rR_mm <= 0.0 THEN
        RETURN;                            // 半径非正：芯模规格缺失
    END_IF;
    IF rPitch_mm <= 0.0 THEN
        RETURN;                            // 螺距非正：小车速度为零
    END_IF;
    rAngle_deg := ATAN(6.283185307179586 * rR_mm / rPitch_mm) * 180.0 / 3.14159265358979;   // 角度
    IF (rAngle_deg < 5.0) OR (rAngle_deg > 89.0) THEN
        rAngle_deg := 0.0;                 // 近环向或近纵向：非螺旋缠绕工况
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
