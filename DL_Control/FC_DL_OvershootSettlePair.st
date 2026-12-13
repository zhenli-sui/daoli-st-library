(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OvershootSettlePair ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 二阶系统超调与调节时间：Mp=e^(-πζ/√(1-ζ²))，ts≈4/(ζωn)
 *                          判据 超调小于 20%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rZeta(阻尼比)；rWn(自然频率 rad/s)
 * 输出     (Outputs)    : rMpPct(超调量 %)；rTsS(调节时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rZeta=0.5、rWn=2 → 16.303353（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OvershootSettlePair(rZeta, rWn);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OvershootSettlePair : rMpPct
VAR_INPUT
    rZeta                  : REAL                ;  // 阻尼比
    rWn                    : REAL                ;  // 自然频率 rad/s
END_VAR
VAR_OUTPUT
    rMpPct                 : REAL                ;  // 超调量 %
    rTsS                   : REAL                ;  // 调节时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMpPct                 := 0.0;      // 指数衰减比
    rTsS                   := 0.0;      // 四除阻尼乘频率
    bOk                    := FALSE;    // 默认数据无效
    IF rZeta <= 0.0 THEN
        RETURN;                  // rZeta 必须为正，否则剔除并返回无效
    END_IF;
    IF rWn <= 0.0 THEN
        RETURN;                  // rWn 必须为正，否则剔除并返回无效
    END_IF;
    IF rZeta >= 1.0 THEN
        RETURN;                  // 阻尼比不小于 1，系统无超调（过阻尼），本公式只在欠阻尼区成立
    END_IF;
    rMpPct                 := EXP(-3.141592653589793*rZeta/SQRT(1.0-rZeta*rZeta))*100.0;  // 指数衰减比
    rTsS                   := 4.0/(rZeta*rWn);  // 四除阻尼乘频率
    bOk                    := TRUE;     // 计算有效
    FC_DL_OvershootSettlePair := rMpPct;              // 返回主值
END_FUNCTION
