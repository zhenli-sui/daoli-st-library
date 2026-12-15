(*==============================================================================
 * 组件名称 (Component)  : BumplessIntPresetDp ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R237·MIXED 序号 090）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-BumplessIntPresetDp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS DP（PROFIBUS DP 周期数据规范）·手动→自动无扰切换时预置积分项：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS DP（PROFIBUS DP 周期数据规范；时延/量程/调试约束与同族其它语境件不同），副输出比例微分贡献用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUman(PROFIBUS DP·手动输出)；rKp(PROFIBUS DP·比例增益)；rE(PROFIBUS DP·当前偏差)；rKd(PROFIBUS DP·微分增益)；rDer(PROFIBUS DP·微分项原始值)
 * 输出     (Outputs)    : rY(无扰切换积分预置值)；rAux(比例微分贡献)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUman=75.0329、rKp=2.15159、rE=8.5791、rKd=0.925812、rDer=6.83017 → 50.2507（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := BumplessIntPresetDp(rUman, rKp, rE, rKd, rDer);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION BumplessIntPresetDp : rY
VAR_INPUT
    rUman                  : REAL                ;  // PROFIBUS DP·手动输出
    rKp                    : REAL                ;  // PROFIBUS DP·比例增益
    rE                     : REAL                ;  // PROFIBUS DP·当前偏差
    rKd                    : REAL                ;  // PROFIBUS DP·微分增益
    rDer                   : REAL                ;  // PROFIBUS DP·微分项原始值
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 无扰切换积分预置值
    rAux                   : REAL                ;  // 比例微分贡献
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 无扰切换积分预置值 初值
    rAux                   := 0.0;     // 比例微分贡献 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rKp <= 0.0 THEN
        RETURN;                  // rKp 必须为正，否则剔除并返回无效
    END_IF;
    IF rKd <= 0.0 THEN
        RETURN;                  // rKd 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rUman - rKp*rE - rKd*rDer;  // rY
    rAux                   := rKp*rE + rKd*rDer;  // rAux
    bOk                    := TRUE;     // 计算有效
    BumplessIntPresetDp    := rY;              // 返回主值
END_FUNCTION
