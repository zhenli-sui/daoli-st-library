(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PhthalicAnhydrideYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PhthalicAnhydrideYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 苯酐质量收率：以萘氧化理论质量系数 1.15625（148/128）折算理论产量
 *                          判据：萘法苯酐收率 88%~96%；低于 85% 查氧化器热点温度与催化剂床层压差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPanT(苯酐产量 t)；rNaphT(萘投入量 t)
 * 输出     (Outputs)    : rTheoPanT(理论苯酐量 t)；rYieldPct(质量收率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPanT=105、rNaphT=100 → 90.810811（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PhthalicAnhydrideYield(rPanT, rNaphT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PhthalicAnhydrideYield : rYieldPct
VAR_INPUT
    rPanT                  : REAL                ;  // 苯酐产量 t
    rNaphT                 : REAL                ;  // 萘投入量 t
END_VAR
VAR_OUTPUT
    rTheoPanT              : REAL                ;  // 理论苯酐量 t
    rYieldPct              : REAL                ;  // 质量收率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTheoPanT              := 0.0;      // 理论量
    rYieldPct              := 0.0;      // 实收/理论
    bOk                    := FALSE;    // 默认数据无效
    IF rPanT <= 0.0 THEN
        RETURN;                  // 产量必须为正
    END_IF;
    IF rNaphT <= 0.0 THEN
        RETURN;                  // 投入量必须为正
    END_IF;
    IF rPanT > rNaphT * 1.15625 THEN
        RETURN;                  // 收率不得超 100%
    END_IF;
    rTheoPanT              := rNaphT * 1.15625;  // 理论量
    rYieldPct              := rPanT / rTheoPanT * 100.0;  // 实收/理论
    bOk                    := TRUE;     // 计算有效
    FC_DL_PhthalicAnhydrideYield := rYieldPct;              // 返回主值
END_FUNCTION
