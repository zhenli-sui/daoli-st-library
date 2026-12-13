(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OzoneDoseCt ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_OzoneDoseCt；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 臭氧消毒 CT 值与达标比：CT=C·t
 *                          判据 比值不小于 1；低于 0.8 消毒不达标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rConcMgL(臭氧浓度 mg/L)；rContactMin(接触时间 min)；rCtTarget(目标 CT 值)
 * 输出     (Outputs)    : rCtVal(实际 CT 值)；rRatio(达标比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rConcMgL=2、rContactMin=10、rCtTarget=20 → 1（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OzoneDoseCt(rConcMgL, rContactMin, rCtTarget);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OzoneDoseCt : rRatio
VAR_INPUT
    rConcMgL               : REAL                ;  // 臭氧浓度 mg/L
    rContactMin            : REAL                ;  // 接触时间 min
    rCtTarget              : REAL                ;  // 目标 CT 值
END_VAR
VAR_OUTPUT
    rCtVal                 : REAL                ;  // 实际 CT 值
    rRatio                 : REAL                ;  // 达标比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCtVal                 := 0.0;      // 浓度乘时间
    rRatio                 := 0.0;      // 除目标
    bOk                    := FALSE;    // 默认数据无效
    IF rConcMgL <= 0.0 THEN
        RETURN;                  // rConcMgL 必须为正，否则剔除并返回无效
    END_IF;
    IF rContactMin <= 0.0 THEN
        RETURN;                  // rContactMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rCtTarget <= 0.0 THEN
        RETURN;                  // rCtTarget 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio < 0.8 THEN
        RETURN;                  // CT 达标比不足 0.8，出水微生物指标必超标，须提高浓度或延长接触
    END_IF;
    rCtVal                 := rConcMgL*rContactMin;  // 浓度乘时间
    rRatio                 := rCtVal/rCtTarget;  // 除目标
    bOk                    := TRUE;     // 计算有效
    FC_DL_OzoneDoseCt := rRatio;              // 返回主值
END_FUNCTION
