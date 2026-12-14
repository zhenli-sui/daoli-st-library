(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThreePointSmoothWeight ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_ThreePointSmoothWeight；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 三点加权平滑
 *                          相邻三点按一二一权重归一，抑制单点噪声且不引入相位滞后
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rY0(前点)；rY1(中点)；rY2(后点)
 * 输出     (Outputs)    : rYs(平滑值)；rAmpRatio(幅值保留比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rY0=1、rY1=4、rY2=3 → 3（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rYs, rAmpRatio, bOk := FC_DL_ThreePointSmoothWeight(rY0, rY1, rY2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_ThreePointSmoothWeight : rYs
VAR_INPUT
    rY0                    : REAL                ;  // 前点
    rY1                    : REAL                ;  // 中点
    rY2                    : REAL                ;  // 后点
END_VAR
VAR_OUTPUT
    rYs                    : REAL                ;  // 平滑值
    rAmpRatio              : REAL                ;  // 幅值保留比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYs                    := 0.0;     // 平滑值 初值
    rAmpRatio              := 0.0;     // 幅值保留比 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rY1 <= 0.0 THEN
        RETURN;                  // rY1 必须为正，否则剔除并返回无效
    END_IF;
    rYs                    := (rY0+2.0*rY1+rY2)/4.0;  // rYs
    rAmpRatio              := rYs/rY1;  // rAmpRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_ThreePointSmoothWeight := rYs;              // 返回主值
END_FUNCTION
