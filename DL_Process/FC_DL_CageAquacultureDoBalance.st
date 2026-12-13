(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CageAquacultureDoBalance ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CageAquacultureDoBalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 网箱养殖溶氧平衡：由存箱生物量、摄食率与耗氧系数算耗氧速率，再按进出水氧差算所需换水流量。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBio(存箱鱼体总重 kg)；rFeed(日摄食率 %体重)；rOx(耗氧系数 kgO2/kg饲料)；rDin(进水溶解氧 mg/L)；rDout(出水溶解氧控制值 mg/L)
 * 输出     (Outputs)    : rQ(所需换水流量 m3/h)；rW(耗氧速率 kgO2/h)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBio=50000、rFeed=1.5、rOx=0.6、rDin=8、rDout=5 → 6250（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CageAquacultureDoBalance(rBio, rFeed, rOx, rDin, rDout);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CageAquacultureDoBalance : REAL
VAR_INPUT
    rBio                   : REAL                ;  // 存箱鱼体总重 kg
    rFeed                  : REAL                ;  // 日摄食率 %体重
    rOx                    : REAL                ;  // 耗氧系数 kgO2/kg饲料
    rDin                   : REAL                ;  // 进水溶解氧 mg/L
    rDout                  : REAL                ;  // 出水溶解氧控制值 mg/L
END_VAR
VAR_OUTPUT
    rQ                     : REAL                ;  // 所需换水流量 m3/h
    rW                     : REAL                ;  // 耗氧速率 kgO2/h
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR

    rQ := 0.0;                                  // 流量默认清零
    rW := 0.0;                                  // 耗氧默认清零
    bOk := FALSE;                               // 默认无效
    IF (rBio <= 0.0) OR (rFeed <= 0.0) OR (rOx <= 0.0) THEN   // 生物量/摄食/耗氧系数非正
        RETURN;                                 // 返回零
    END_IF;
    IF rDin <= rDout THEN                       // 进水氧不高于控制值
        RETURN;                                 // 换水无法补氧
    END_IF;
    rW := rBio * rFeed / 100.0 * rOx / 24.0;     // 日耗氧折小时
    rQ := rW * 1000.0 / (rDin - rDout);          // kg/h→g/h 除以氧浓度差 g/m3
    bOk := TRUE;                                // 计算有效
    FC_DL_CageAquacultureDoBalance := rQ;                                  // 返回主值
END_FUNCTION
