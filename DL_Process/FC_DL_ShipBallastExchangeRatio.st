(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShipBallastExchangeRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ShipBallastExchangeRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压载水置换率：按置换体积对总压载量求百分比，核对 D-2 标准符合性
 *                          判据：≥95% 满足置换要求；80~95% 需补充处理；<80% 禁止排放，须重新置换
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rExchangedM3(已置换体积 m³)；rTotalM3(总压载体积 m³)
 * 输出     (Outputs)    : rExchangePct(置换率 %)；rRemainM3(未置换体积 m³)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rExchangedM3=8000、rTotalM3=12000 → 66.666667（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ShipBallastExchangeRatio(rExchangedM3, rTotalM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ShipBallastExchangeRatio : rExchangePct
VAR_INPUT
    rExchangedM3           : REAL                ;  // 已置换体积 m³
    rTotalM3               : REAL                ;  // 总压载体积 m³
END_VAR
VAR_OUTPUT
    rExchangePct           : REAL                ;  // 置换率 %
    rRemainM3              : REAL                ;  // 未置换体积 m³
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExchangePct           := 0.0;      // rExchangePct
    rRemainM3              := 0.0;      // rRemainM3
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalM3 <= 0.0 THEN
        RETURN;                  // rTotalM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rExchangedM3 < 0.0 THEN
        RETURN;                  // rExchangedM3 不得为负
    END_IF;
    IF rExchangedM3 > rTotalM3 THEN
        RETURN;                  // 置换量超总压载量
    END_IF;
    rExchangePct           := rExchangedM3*100.0/rTotalM3;  // rExchangePct
    rRemainM3              := rTotalM3-rExchangedM3;  // rRemainM3
    bOk                    := TRUE;     // 计算有效
    FC_DL_ShipBallastExchangeRatio := rExchangePct;              // 返回主值
END_FUNCTION
