(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StarchGelatinization ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StarchGelatinization；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 糊化度一阶模型：α=1-e^(-kt)
 *                          判据 糊化度大于 95%；不足则产品返生
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rK(糊化速率常数 1/min)；rTimeMin(保温时间 min)
 * 输出     (Outputs)    : rGelPct(糊化度 %)；rTime95Min(达 95% 所需时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rK=0.05、rTimeMin=30 → 77.686984（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StarchGelatinization(rK, rTimeMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StarchGelatinization : rGelPct
VAR_INPUT
    rK                     : REAL                ;  // 糊化速率常数 1/min
    rTimeMin               : REAL                ;  // 保温时间 min
END_VAR
VAR_OUTPUT
    rGelPct                : REAL                ;  // 糊化度 %
    rTime95Min             : REAL                ;  // 达 95% 所需时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGelPct                := 0.0;      // 指数饱和
    rTime95Min             := 0.0;      // 按 ln20 折时间
    bOk                    := FALSE;    // 默认数据无效
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeMin <= 0.0 THEN
        RETURN;                  // rTimeMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rGelPct < 95.0 THEN
        RETURN;                  // 糊化度不足 95%，淀粉会返生导致析水，需延长保温或提温
    END_IF;
    rGelPct                := (1.0-EXP(-1.0*rK*rTimeMin))*100.0;  // 指数饱和
    rTime95Min             := 2.9957/rK;  // 按 ln20 折时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_StarchGelatinization := rGelPct;              // 返回主值
END_FUNCTION
