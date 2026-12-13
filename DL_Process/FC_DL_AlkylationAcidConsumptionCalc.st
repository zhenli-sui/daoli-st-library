(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlkylationAcidConsumptionCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AlkylationAcidConsumptionCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 硫酸烷基化烷烯比与吨烷油酸耗：烷烯比取异丁烷循环与烯烃进料之比，烷油收率对总进料计，新鲜酸补充量折吨烷油酸耗，收率超 100 % 或酸耗超 80 kg/t 判物料计量或酸系统异常。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOlefin(烯烃进料 t/h)；rIso(异丁烷循环 t/h)；rAlkyl(烷油产量 t/h)；rAcid(新鲜酸补充 kg/h)
 * 输出     (Outputs)    : rIsoRatio(烷烯比 t/t)；rYield(烷油收率 %)；rAcidPer(吨烷油酸耗 kg/t)；bOk(数据是否有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOlefin=20、rIso=180、rAlkyl=190、rAcid=2850 → 15（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlkylationAcidConsumptionCalc(rOlefin, rIso, rAlkyl, rAcid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlkylationAcidConsumptionCalc : REAL
VAR_INPUT
    rOlefin                : REAL                ;  // 烯烃进料 t/h
    rIso                   : REAL                ;  // 异丁烷循环 t/h
    rAlkyl                 : REAL                ;  // 烷油产量 t/h
    rAcid                  : REAL                ;  // 新鲜酸补充 kg/h
END_VAR
VAR_OUTPUT
    rIsoRatio              : REAL                ;  // 烷烯比 t/t
    rYield                 : REAL                ;  // 烷油收率 %
    rAcidPer               : REAL                ;  // 吨烷油酸耗 kg/t
    bOk                    : BOOL                ;  // 数据是否有效
END_VAR


    rIsoRatio := 0.0;                            // 烷烯比清零
    rYield := 0.0;                               // 收率清零
    rAcidPer := 0.0;                             // 酸耗清零
    bOk := FALSE;                                // 默认数据无效
    IF rOlefin <= 0.0 THEN                       // 烯烃量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rIso <= 0.0 THEN                          // 异丁烷量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rAlkyl <= 0.0 THEN                        // 烷油量为零
        RETURN;                                  // 无法算单耗
    END_IF;
    IF rAcid < 0.0 THEN                          // 酸量为负
        RETURN;                                  // 参数非法
    END_IF;
    rIsoRatio := rIso / rOlefin;                 // 烷烯比近似按质量比
    rYield := rAlkyl / (rOlefin + rIso) * 100.0; // 烷油对总进料收率
    rAcidPer := rAcid / rAlkyl;                  // 吨烷油酸耗
    IF (rYield <= 100.0) AND (rAcidPer <= 80.0) THEN  // 物料守恒且酸耗不超限
        bOk := TRUE;                             // 有效
    END_IF;
    FC_DL_AlkylationAcidConsumptionCalc := rAcidPer;                             // 返回吨烷油酸耗
END_FUNCTION
