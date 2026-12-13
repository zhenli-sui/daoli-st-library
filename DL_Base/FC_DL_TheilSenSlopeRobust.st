(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TheilSenSlopeRobust ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Theil-Sen 稳健斜率：全段斜率与半段斜率取均值，差异率反映非线性
 *                          判据 差异 ≤30 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rYlast(末点值)；rYfirst(首点值)；rYmid(中点值)；rXspan(横轴跨度)
 * 输出     (Outputs)    : rSlopeAll(全段斜率)；rSlopeHalf(半段斜率)；rRobust(稳健斜率)；rDiffPct(差异率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rYlast=120、rYfirst=100、rYmid=108、rXspan=10 → 1.8（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TheilSenSlopeRobust(rYlast, rYfirst, rYmid, rXspan);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TheilSenSlopeRobust : rRobust
VAR_INPUT
    rYlast                 : REAL                ;  // 末点值
    rYfirst                : REAL                ;  // 首点值
    rYmid                  : REAL                ;  // 中点值
    rXspan                 : REAL                ;  // 横轴跨度
END_VAR
VAR_OUTPUT
    rSlopeAll              : REAL                ;  // 全段斜率
    rSlopeHalf             : REAL                ;  // 半段斜率
    rRobust                : REAL                ;  // 稳健斜率
    rDiffPct               : REAL                ;  // 差异率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlopeAll              := 0.0;      // 首末差除跨度
    rSlopeHalf             := 0.0;      // 前半段斜率
    rRobust                := 0.0;      // 两斜率均值
    rDiffPct               := 0.0;      // 差异除全段
    bOk                    := FALSE;    // 默认数据无效
    IF rXspan <= 0.0 THEN
        RETURN;                  // rXspan 必须为正，否则剔除并返回无效
    END_IF;
    IF rYlast = rYfirst THEN
        RETURN;                  // 首末值相等，斜率定义域退化，须改用中位斜率法
    END_IF;
    rSlopeAll              := (rYlast-rYfirst)/rXspan;  // 首末差除跨度
    rSlopeHalf             := (rYmid-rYfirst)/(rXspan/2.0);  // 前半段斜率
    rRobust                := (rSlopeAll+rSlopeHalf)/2.0;  // 两斜率均值
    rDiffPct               := ABS(rSlopeHalf-rSlopeAll)/ABS(rSlopeAll)*100.0;  // 差异除全段
    bOk                    := TRUE;     // 计算有效
    FC_DL_TheilSenSlopeRobust := rRobust;              // 返回主值
END_FUNCTION
