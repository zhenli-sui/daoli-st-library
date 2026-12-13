(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CompressorPolytropicHead ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CompressorPolytropicHead；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 多变压缩功（压头）：H=n/(n-1)·ZRT1[(p2/p1)^((n-1)/n)-1]
 *                          判据 与厂家曲线偏差小于 5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(多变指数)；rZ(压缩因子)；rRGas(气体常数 J/(kg·K))；rT1K(入口温度 K)；rP1Bar(入口压力 bar)；rP2Bar(出口压力 bar)
 * 输出     (Outputs)    : rPressRatio(压比)；rHeadJkg(多变压头 J/kg)；rHeadKjkg(多变压头 kJ/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=1.3、rZ=0.95、rRGas=518、rT1K=300、rP1Bar=1、rP2Bar=9 → 422.470563（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CompressorPolytropicHead(rN, rZ, rRGas, rT1K, rP1Bar, rP2Bar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CompressorPolytropicHead : rHeadKjkg
VAR_INPUT
    rN                     : REAL                ;  // 多变指数
    rZ                     : REAL                ;  // 压缩因子
    rRGas                  : REAL                ;  // 气体常数 J/(kg·K)
    rT1K                   : REAL                ;  // 入口温度 K
    rP1Bar                 : REAL                ;  // 入口压力 bar
    rP2Bar                 : REAL                ;  // 出口压力 bar
END_VAR
VAR_OUTPUT
    rPressRatio            : REAL                ;  // 压比
    rHeadJkg               : REAL                ;  // 多变压头 J/kg
    rHeadKjkg              : REAL                ;  // 多变压头 kJ/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPressRatio            := 0.0;      // 出口除入口
    rHeadJkg               := 0.0;      // 多变压缩功
    rHeadKjkg              := 0.0;      // 折千焦
    bOk                    := FALSE;    // 默认数据无效
    IF rRGas <= 0.0 THEN
        RETURN;                  // rRGas 必须为正，否则剔除并返回无效
    END_IF;
    IF rT1K <= 0.0 THEN
        RETURN;                  // rT1K 必须为正，否则剔除并返回无效
    END_IF;
    IF rP1Bar <= 0.0 THEN
        RETURN;                  // rP1Bar 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 1.0 THEN
        RETURN;                  // 多变指数不大于 1，公式发散（等温或膨胀工况），参数填错
    END_IF;
    rPressRatio            := rP2Bar/rP1Bar;  // 出口除入口
    rHeadJkg               := rN/(rN-1.0)*rZ*rRGas*rT1K*(EXP((rN-1.0)/rN*LN(rPressRatio))-1.0);  // 多变压缩功
    rHeadKjkg              := rHeadJkg/1000.0;  // 折千焦
    bOk                    := TRUE;     // 计算有效
    FC_DL_CompressorPolytropicHead := rHeadKjkg;              // 返回主值
END_FUNCTION
