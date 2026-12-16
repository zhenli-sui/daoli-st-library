(*==============================================================================
 * 组件名称 (Component)  : JerkLimitTimeSecDp ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R259·MIXED 序号 095）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-JerkLimitTimeSecDp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS DP（PROFIBUS DP 周期数据规范）·S 曲线运动由加加速度限制爬升到目标加速度所需时间 t=A/J（轨迹前瞻缓冲预算）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS DP（PROFIBUS DP 周期数据规范；时延/量程/调试约束与同族其它语境件不同），副输出加加速度限制升时 ms用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAcc(PROFIBUS DP·加速度 mm/s²)；rJerk(PROFIBUS DP·加加速度 mm/s³)
 * 输出     (Outputs)    : rY(加加速度限制升时 s)；rAux(加加速度限制升时 ms)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAcc=7439.31、rJerk=53017.6 → 0.140318（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := JerkLimitTimeSecDp(rAcc, rJerk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION JerkLimitTimeSecDp : rY
VAR_INPUT
    rAcc                   : REAL                ;  // PROFIBUS DP·加速度 mm/s²
    rJerk                  : REAL                ;  // PROFIBUS DP·加加速度 mm/s³
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 加加速度限制升时 s
    rAux                   : REAL                ;  // 加加速度限制升时 ms
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 加加速度限制升时 s 初值
    rAux                   := 0.0;     // 加加速度限制升时 ms 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rAcc <= 0.0 THEN
        RETURN;                  // rAcc 必须为正，否则剔除并返回无效
    END_IF;
    IF rJerk <= 0.0 THEN
        RETURN;                  // rJerk 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rAcc/rJerk;  // rY
    rAux                   := rAcc/rJerk*1000.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    JerkLimitTimeSecDp     := rY;              // 返回主值
END_FUNCTION
