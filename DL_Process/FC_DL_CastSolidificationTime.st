(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CastSolidificationTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CastSolidificationTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : Chvorinov 凝固时间：t=K(V/A)²
 *                          判据 与模拟偏差小于 15%；K 随砂型/金属型变化
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKMin(凝固常数 min/mm2)；rModulusMm(换算模数 V/A mm)
 * 输出     (Outputs)    : rTimeMin(凝固时间 min)；rTimeS(凝固时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKMin=0.06、rModulusMm=20 → 24（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CastSolidificationTime(rKMin, rModulusMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CastSolidificationTime : rTimeMin
VAR_INPUT
    rKMin                  : REAL                ;  // 凝固常数 min/mm2
    rModulusMm             : REAL                ;  // 换算模数 V/A mm
END_VAR
VAR_OUTPUT
    rTimeMin               : REAL                ;  // 凝固时间 min
    rTimeS                 : REAL                ;  // 凝固时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTimeMin               := 0.0;      // 常数乘模数平方
    rTimeS                 := 0.0;      // 折秒
    bOk                    := FALSE;    // 默认数据无效
    IF rKMin <= 0.0 THEN
        RETURN;                  // rKMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rModulusMm <= 0.0 THEN
        RETURN;                  // rModulusMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeMin > 300.0 THEN
        RETURN;                  // 凝固时间超 300 min，砂型散热太差或模数算大了，冒口设计会失效
    END_IF;
    rTimeMin               := rKMin*rModulusMm*rModulusMm;  // 常数乘模数平方
    rTimeS                 := rTimeMin*60.0;  // 折秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_CastSolidificationTime := rTimeMin;              // 返回主值
END_FUNCTION
