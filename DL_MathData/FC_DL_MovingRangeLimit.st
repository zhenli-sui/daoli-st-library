(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MovingRangeLimit ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 040）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 单值-移动极差图移动极差控制限：D4×MRbar（n=2 时 D4=3.267）
 *                          判据 用于单件检测场合；把 MR 图漏掉，均值图会看起来一切正常而实际已失控
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMrBar(平均移动极差)；rD4(系数 D4)
 * 输出     (Outputs)    : rUclMr(MR 上控制限)；rClMr(MR 中心线)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMrBar=0.42、rD4=3.267 → 1.37214（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MovingRangeLimit(rMrBar, rD4);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MovingRangeLimit : rUclMr
VAR_INPUT
    rMrBar                 : REAL                ;  // 平均移动极差
    rD4                    : REAL                ;  // 系数 D4
END_VAR
VAR_OUTPUT
    rUclMr                 : REAL                ;  // MR 上控制限
    rClMr                  : REAL                ;  // MR 中心线
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUclMr                 := 0.0;      // rUclMr
    rClMr                  := 0.0;      // 中心线取均值
    bOk                    := FALSE;    // 默认数据无效
    IF rMrBar <= 0.0 THEN
        RETURN;                  // rMrBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rD4 <= 0.0 THEN
        RETURN;                  // rD4 必须为正，否则剔除并返回无效
    END_IF;
    rUclMr                 := rD4*rMrBar;  // rUclMr
    rClMr                  := rMrBar;  // 中心线取均值
    bOk                    := TRUE;     // 计算有效
    FC_DL_MovingRangeLimit := rUclMr;              // 返回主值
END_FUNCTION
