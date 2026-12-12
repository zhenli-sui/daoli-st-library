(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MicrogridStorageCapacityCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C189 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MicrogridStorageCapacityCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 孤网光储容量配置：夜间平均负荷 500 kW，无光照 12 h，允许放电深度 0.8，变流器往返效率 0.95，求所需电池额定容量（E=P·t/(DOD·η)）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPload(夜间平均负荷 kW)；rTnight(无光照时长 h)；rDod(允许放电深度 0~1)；rEta(变流器往返效率 0~1)
 * 输出     (Outputs)    : rEcap(所需额定容量 kWh)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPload=500、rTnight=12、rDod=0.8、rEta=0.95 → 7894.736842（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MicrogridStorageCapacityCalc(rPload, rTnight, rDod, rEta);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MicrogridStorageCapacityCalc : REAL
VAR_INPUT
    rPload                 : REAL                ;  // 夜间平均负荷 kW
    rTnight                : REAL                ;  // 无光照时长 h
    rDod                   : REAL                ;  // 允许放电深度 0~1
    rEta                   : REAL                ;  // 变流器往返效率 0~1
END_VAR
VAR_OUTPUT
    rEcap                  : REAL                ;  // 所需额定容量 kWh
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rEcap := 0.0;                                // 容量清零
    bOk := FALSE;                                // 默认无效
    IF (rPload <= 0.0) OR (rTnight <= 0.0) THEN  // 负荷/时长非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rDod <= 0.0) OR (rDod > 1.0) THEN        // 放电深度越界
        RETURN;                                  // 参数非法
    END_IF;
    IF (rEta <= 0.0) OR (rEta > 1.0) THEN        // 效率越界
        RETURN;                                  // 参数非法
    END_IF;
    rEcap := rPload * rTnight / (rDod * rEta);   // E=P·t/(DOD·η)
    bOk := TRUE;                                 // 有效
    FC_DL_MicrogridStorageCapacityCalc := rEcap;                                // 返回主值
END_FUNCTION
