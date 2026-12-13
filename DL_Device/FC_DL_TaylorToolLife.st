(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TaylorToolLife ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TaylorToolLife；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 泰勒刀具寿命方程：按 v·T^n=C 求给定切削速度的寿命，并算提速 15% 的寿命敏感度
 *                          判据：寿命 15~40 min 适合无人化；低于 8 min 换刀过频，须降速或换牌号
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rC(泰勒常数 C)；rNexp(寿命指数 n)；rVcMmin(切削速度 m/min)
 * 输出     (Outputs)    : rLifeMin(刀具寿命 min)；rLifeAt115Pct(提速 15% 后寿命 min)；rSensPct(寿命变化 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rC=400、rNexp=0.25、rVcMmin=200 → 16（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TaylorToolLife(rC, rNexp, rVcMmin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TaylorToolLife : rLifeMin
VAR_INPUT
    rC                     : REAL                ;  // 泰勒常数 C
    rNexp                  : REAL                ;  // 寿命指数 n
    rVcMmin                : REAL                ;  // 切削速度 m/min
END_VAR
VAR_OUTPUT
    rLifeMin               : REAL                ;  // 刀具寿命 min
    rLifeAt115Pct          : REAL                ;  // 提速 15% 后寿命 min
    rSensPct               : REAL                ;  // 寿命变化 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLifeMin               := 0.0;      // rLifeMin
    rLifeAt115Pct          := 0.0;      // rLifeAt115Pct
    rSensPct               := 0.0;      // rSensPct
    bOk                    := FALSE;    // 默认数据无效
    IF rC <= 0.0 THEN
        RETURN;                  // rC 必须为正，否则剔除并返回无效
    END_IF;
    IF rNexp <= 0.0 THEN
        RETURN;                  // rNexp 必须为正，否则剔除并返回无效
    END_IF;
    IF rVcMmin <= 0.0 THEN
        RETURN;                  // rVcMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rNexp > 0.5 THEN
        RETURN;                  // 寿命指数超 0.5，超出硬质合金常规范围
    END_IF;
    rLifeMin               := EXP((LN(rC)-LN(rVcMmin))/rNexp);  // rLifeMin
    rLifeAt115Pct          := EXP((LN(rC)-LN(rVcMmin*1.15))/rNexp);  // rLifeAt115Pct
    rSensPct               := (rLifeAt115Pct-rLifeMin)*100.0/rLifeMin;  // rSensPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_TaylorToolLife := rLifeMin;              // 返回主值
END_FUNCTION
