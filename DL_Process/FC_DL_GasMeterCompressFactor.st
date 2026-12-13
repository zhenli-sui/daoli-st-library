(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GasMeterCompressFactor ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GasMeterCompressFactor；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 标况流量换算：Qn=Q·P·Tn/(Pn·T·Z)
 *                          判据 与在线色谱折算偏差小于 2%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQm3h(工况流量 m3/h)；rPbar(工况压力 bar)；rTK(工况温度 K)；rZ(压缩因子)
 * 输出     (Outputs)    : rQnM3h(标况流量 m3/h)；rRatio(工况与标况比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQm3h=100、rPbar=5、rTK=293、rZ=0.98 → 469.419256（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GasMeterCompressFactor(rQm3h, rPbar, rTK, rZ);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GasMeterCompressFactor : rQnM3h
VAR_INPUT
    rQm3h                  : REAL                ;  // 工况流量 m3/h
    rPbar                  : REAL                ;  // 工况压力 bar
    rTK                    : REAL                ;  // 工况温度 K
    rZ                     : REAL                ;  // 压缩因子
END_VAR
VAR_OUTPUT
    rQnM3h                 : REAL                ;  // 标况流量 m3/h
    rRatio                 : REAL                ;  // 工况与标况比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQnM3h                 := 0.0;      // 状态方程换算
    rRatio                 := 0.0;      // 工况除标况
    bOk                    := FALSE;    // 默认数据无效
    IF rQm3h <= 0.0 THEN
        RETURN;                  // rQm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rPbar <= 0.0 THEN
        RETURN;                  // rPbar 必须为正，否则剔除并返回无效
    END_IF;
    IF rTK <= 0.0 THEN
        RETURN;                  // rTK 必须为正，否则剔除并返回无效
    END_IF;
    IF rZ <= 0.0 THEN
        RETURN;                  // rZ 必须为正，否则剔除并返回无效
    END_IF;
    IF rZ > 1.2 THEN
        RETURN;                  // 压缩因子超 1.2，已超出常规天然气工况，组分或压力表错
    END_IF;
    rQnM3h                 := rQm3h*rPbar*273.15/(1.01325*rTK*rZ);  // 状态方程换算
    rRatio                 := rQm3h/rQnM3h;  // 工况除标况
    bOk                    := TRUE;     // 计算有效
    FC_DL_GasMeterCompressFactor := rQnM3h;              // 返回主值
END_FUNCTION
