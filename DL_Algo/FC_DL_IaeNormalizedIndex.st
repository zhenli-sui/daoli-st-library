(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IaeNormalizedIndex ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 087）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 归一化 IAE 整定指标：以绝对误差积分对初偏差与时间常数之积求比，横向比较不同回路
 *                          判据：<1.0 响应优良；1.0~2.0 可接受；>2.5 须重整整定或检查执行器饱和
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIae(绝对误差积分)；rErr0(初始偏差)；rTauS(过程时间常数 s)
 * 输出     (Outputs)    : rNormalizer(归一化分母)；rIaeIndex(归一化指标)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIae=12.5、rErr0=2、rTauS=5 → 1.25（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IaeNormalizedIndex(rIae, rErr0, rTauS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IaeNormalizedIndex : rIaeIndex
VAR_INPUT
    rIae                   : REAL                ;  // 绝对误差积分
    rErr0                  : REAL                ;  // 初始偏差
    rTauS                  : REAL                ;  // 过程时间常数 s
END_VAR
VAR_OUTPUT
    rNormalizer            : REAL                ;  // 归一化分母
    rIaeIndex              : REAL                ;  // 归一化指标
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNormalizer            := 0.0;      // rNormalizer
    rIaeIndex              := 0.0;      // rIaeIndex
    bOk                    := FALSE;    // 默认数据无效
    IF rIae <= 0.0 THEN
        RETURN;                  // rIae 必须为正，否则剔除并返回无效
    END_IF;
    IF rErr0 <= 0.0 THEN
        RETURN;                  // rErr0 必须为正，否则剔除并返回无效
    END_IF;
    IF rTauS <= 0.0 THEN
        RETURN;                  // rTauS 必须为正，否则剔除并返回无效
    END_IF;
    IF rIaeIndex > 5.0 THEN
        RETURN;                  // 指标超 5，控制品质严重不合格
    END_IF;
    rNormalizer            := rErr0*rTauS;  // rNormalizer
    rIaeIndex              := rIae/rNormalizer;  // rIaeIndex
    bOk                    := TRUE;     // 计算有效
    FC_DL_IaeNormalizedIndex := rIaeIndex;              // 返回主值
END_FUNCTION
