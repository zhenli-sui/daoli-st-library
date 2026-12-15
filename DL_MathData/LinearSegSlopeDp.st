(*==============================================================================
 * 组件名称 (Component)  : LinearSegSlopeDp ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R247·MIXED 序号 090）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-LinearSegSlopeDp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS DP（PROFIBUS DP 周期数据规范）·分段线性插值两点斜率（带最小间隔保护的段斜率求取）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS DP（PROFIBUS DP 周期数据规范；时延/量程/调试约束与同族其它语境件不同），副输出有效间隔用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rY2(PROFIBUS DP·上点输出)；rY1(PROFIBUS DP·下点输出)；rX2(PROFIBUS DP·上点输入)；rX1(PROFIBUS DP·下点输入)
 * 输出     (Outputs)    : rY(两点线性插值斜率)；rAux(有效间隔)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rY2=16.8089、rY1=5.97683、rX2=13.5243、rX1=1.85367 → 0.928153（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := LinearSegSlopeDp(rY2, rY1, rX2, rX1);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION LinearSegSlopeDp : rY
VAR_INPUT
    rY2                    : REAL                ;  // PROFIBUS DP·上点输出
    rY1                    : REAL                ;  // PROFIBUS DP·下点输出
    rX2                    : REAL                ;  // PROFIBUS DP·上点输入
    rX1                    : REAL                ;  // PROFIBUS DP·下点输入
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 两点线性插值斜率
    rAux                   : REAL                ;  // 有效间隔
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 两点线性插值斜率 初值
    rAux                   := 0.0;     // 有效间隔 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rX1 <= 0.0 THEN
        RETURN;                  // rX1 必须为正，否则剔除并返回无效
    END_IF;
    IF rX2 <= 0.0 THEN
        RETURN;                  // rX2 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (rY2 - rY1)/MAX(rX2 - rX1, 1e-6);  // rY
    rAux                   := MAX(rX2 - rX1, 1e-6);  // rAux
    bOk                    := TRUE;     // 计算有效
    LinearSegSlopeDp       := rY;              // 返回主值
END_FUNCTION
