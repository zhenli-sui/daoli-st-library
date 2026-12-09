(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DiagGisSf6GasDensityWatch
 * 类型 (Type)           : FUNCTION_BLOCK
 * 目录 (Category)       : DL_Diag ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   GIS 组合电器 SF6 气体密度监视。
 *   按实测压力与温度折算到 20 ℃ 额定密度，
 *   密度低于补气值与闭锁值时分别给出补气与闭锁告警，并锁存闭锁。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SF6 气体状态方程近似：P20 = P·(293.15/(273.15+T))
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 实测压力 0..1 MPa；温度 -40..80 ℃；补气密度 0..1；闭锁密度 0..1
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] bEn               : BOOL ｜ 使能
// [IN] rPressMpa         : REAL ｜ 实测压力 MPa
// [IN] rTempC            : REAL ｜ 气体温度 ℃
// [IN] rFillDensity      : REAL ｜ 补气密度阈值
// [IN] rLockDensity      : REAL ｜ 闭锁密度阈值
// [IN] bReset            : BOOL ｜ 闭锁复位
// [OUT] rDensity20        : REAL ｜ 20 ℃ 折算密度
// [OUT] bFillAlarm        : BOOL ｜ 补气告警
// [OUT] bLockAlarm        : BOOL ｜ 闭锁告警锁存
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: D20=P*293.15/(273.15+T)；D20<补气值→补气；D20<闭锁值→闭锁锁存
// 调用示例 / usage:
//   fbSf6(bEn := TRUE, rPressMpa := 0.42, rTempC := 35.0, rFillDensity := 0.40, rLockDensity := 0.35, bReset := FALSE);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DiagGisSf6GasDensityWatch
VAR_INPUT
    bEn          : BOOL   ; // 使能
    rPressMpa    : REAL   ; // 实测压力 MPa
    rTempC       : REAL   ; // 气体温度 ℃
    rFillDensity : REAL   ; // 补气密度阈值
    rLockDensity : REAL   ; // 闭锁密度阈值
    bReset       : BOOL   ; // 闭锁复位

END_VAR
VAR_OUTPUT
    rDensity20   : REAL   ; // 20 ℃ 折算密度
    bFillAlarm   : BOOL   ; // 补气告警
    bLockAlarm   : BOOL   ; // 闭锁告警锁存
    bOk          : BOOL   ; // 参数合法

END_VAR
VAR
        rRatio : REAL ;  // 温度折算比
END_VAR
        bOk := FALSE;
        IF (rPressMpa < 0.0) OR (rPressMpa > 1.0) THEN
            RETURN;
        END_IF;
        IF (rTempC < -40.0) OR (rTempC > 80.0) THEN
            RETURN;
        END_IF;
        IF rLockDensity > rFillDensity THEN
            RETURN;
        END_IF;
        bOk := TRUE;
        IF NOT bEn THEN
            RETURN;
        END_IF;
        (* 绝对温度折算到 293.15 K（20 ℃）*)
        rRatio := 293.15 / (273.15 + rTempC);
        rDensity20 := rPressMpa * rRatio;
        bFillAlarm := rDensity20 < rFillDensity;
        (* 闭锁告警一旦触发即锁存，须人工复位 *)
        IF bLockAlarm THEN
            IF bReset THEN
                bLockAlarm := FALSE;
            END_IF;
        ELSIF rDensity20 < rLockDensity THEN
            bLockAlarm := TRUE;
        END_IF;
END_FUNCTION_BLOCK
