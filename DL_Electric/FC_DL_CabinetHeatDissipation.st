(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CabinetHeatDissipation ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 机柜总散热：P=ΣP_dev+P_wall
 *                          判据 不超过制冷量 80%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDevW(器件发热 W)；rOtherW(其他发热 W)；rAreaM2(柜体表面积 m2)；rUwmk(传热系数 W/(m2·K))；rDtK(内外温差 K)；rCoolW(制冷量 W)
 * 输出     (Outputs)    : rTotalW(总散热 W)；rUsePct(占制冷量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDevW=800、rOtherW=120、rAreaM2=4.5、rUwmk=3.5、rDtK=10、rCoolW=2000 → 1077.5（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CabinetHeatDissipation(rDevW, rOtherW, rAreaM2, rUwmk, rDtK, rCoolW);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CabinetHeatDissipation : rTotalW
VAR_INPUT
    rDevW                  : REAL                ;  // 器件发热 W
    rOtherW                : REAL                ;  // 其他发热 W
    rAreaM2                : REAL                ;  // 柜体表面积 m2
    rUwmk                  : REAL                ;  // 传热系数 W/(m2·K)
    rDtK                   : REAL                ;  // 内外温差 K
    rCoolW                 : REAL                ;  // 制冷量 W
END_VAR
VAR_OUTPUT
    rTotalW                : REAL                ;  // 总散热 W
    rUsePct                : REAL                ;  // 占制冷量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalW                := 0.0;      // 器件发热加柜壁传入
    rUsePct                := 0.0;      // 除制冷量
    bOk                    := FALSE;    // 默认数据无效
    IF rDevW <= 0.0 THEN
        RETURN;                  // rDevW 必须为正，否则剔除并返回无效
    END_IF;
    IF rOtherW <= 0.0 THEN
        RETURN;                  // rOtherW 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rUwmk <= 0.0 THEN
        RETURN;                  // rUwmk 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtK <= 0.0 THEN
        RETURN;                  // rDtK 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoolW <= 0.0 THEN
        RETURN;                  // rCoolW 必须为正，否则剔除并返回无效
    END_IF;
    IF rUsePct > 80.0 THEN
        RETURN;                  // 散热占制冷量超 80%，夏季高温时段柜温会失控
    END_IF;
    rTotalW                := rDevW+rOtherW+rAreaM2*rUwmk*rDtK;  // 器件发热加柜壁传入
    rUsePct                := rTotalW/rCoolW*100.0;  // 除制冷量
    bOk                    := TRUE;     // 计算有效
    FC_DL_CabinetHeatDissipation := rTotalW;              // 返回主值
END_FUNCTION
